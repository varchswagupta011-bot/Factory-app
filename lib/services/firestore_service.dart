import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';
import '../models/models.dart';

/// Live Firebase Auth + Cloud Firestore adapter matching `firestore.rules`.
///
/// Activated automatically when `Firebase.initializeApp(...)` succeeds.
/// In unit/widget tests (where Firebase is not initialized), [isReady] is false
/// and `AppStore` seamlessly runs on local in-memory/SharedPreferences state.
class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  static const String adminEmail = 'swatantra.gupta001@gmail.com';
  static const String _laborEmailDomain = 'labor.visorfactory.internal';

  bool get isReady => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;
  User? get currentAuthUser => isReady ? _auth.currentUser : null;

  /// Converts a worker's display name into a deterministic private login email
  /// so workers sign in with **Name + Password** without exposing the `users`
  /// collection publicly before authentication.
  static String laborEmailFromName(String name) {
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safe = slug.isEmpty ? 'worker' : slug;
    return '$safe@$_laborEmailDomain';
  }

  /// Enforces **internet-only** mode by disabling Firestore offline cache
  /// so stale local data is never served when the device is offline.
  Future<void> configurePersistence() async {
    if (!isReady) return;
    try {
      _db.settings = const Settings(persistenceEnabled: false);
    } catch (_) {
      // Ignore if settings were already locked after first read/write.
    }
  }

  // --- Timestamp normalization so models stay pure Dart ---

  Map<String, dynamic> _normalizeDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final raw = Map<String, dynamic>.from(doc.data() ?? const {});
    raw['id'] = raw['id'] ?? doc.id;
    raw.forEach((key, value) {
      if (value is Timestamp) {
        raw[key] = value.toDate().toIso8601String();
      }
    });
    return raw;
  }

  // --- Authentication ---

  Future<UserCredential> _signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      provider.setCustomParameters({'prompt': 'select_account'});
      return _auth.signInWithPopup(provider);
    }
    final googleSignIn = GoogleSignIn(scopes: const ['email', 'profile']);
    final account = await googleSignIn.signIn();
    if (account == null) {
      throw FirebaseAuthException(
        code: 'cancelled',
        message: 'Google sign-in was cancelled.',
      );
    }
    final authTokens = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: authTokens.accessToken,
      idToken: authTokens.idToken,
    );
    return _auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    if (!isReady) return;
    try {
      if (!kIsWeb) {
        final gs = GoogleSignIn();
        if (await gs.isSignedIn()) {
          await gs.signOut();
        }
      }
    } catch (_) {
      // Best-effort Google Sign-In cache clear.
    }
    await _auth.signOut();
  }

  /// Signs in Owner with Google OAuth and strictly enforces [adminEmail].
  Future<AppUser> signInOwnerWithGoogle() async {
    final cred = await _signInWithGoogle();
    final user = cred.user;
    final email = (user?.email ?? '').trim().toLowerCase();
    if (user == null || email != adminEmail.toLowerCase()) {
      await signOut();
      throw FirebaseAuthException(
        code: 'unauthorized-owner',
        message: 'Access denied. Only $adminEmail can sign in as Owner.',
      );
    }

    final docRef = _db.collection('users').doc(user.uid);
    final snap = await docRef.get();
    if (snap.exists) {
      return AppUser.fromMap(_normalizeDoc(snap));
    }

    final owner = AppUser(
      id: user.uid,
      name: (user.displayName?.trim().isNotEmpty ?? false)
          ? user.displayName!.trim()
          : 'Factory Owner',
      role: UserRole.owner,
      phone: user.phoneNumber ?? '',
      email: email,
      active: true,
      profileComplete: true,
      authProvider: 'google',
    );
    await docRef.set(_userToFirestoreMap(owner, includePassword: false));
    return owner;
  }

  /// Signs in Customer with Google OAuth.
  /// Returning customers get their saved profile; new customers get
  /// `profileComplete: false` so the app prompts once for Name & Phone.
  Future<AppUser> signInCustomerWithGoogle() async {
    final cred = await _signInWithGoogle();
    final user = cred.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'missing-user',
        message: 'Unable to retrieve Google account details.',
      );
    }

    final docRef = _db.collection('users').doc(user.uid);
    final snap = await docRef.get();
    if (snap.exists) {
      final existing = AppUser.fromMap(_normalizeDoc(snap));
      if (existing.role != UserRole.customer) {
        await signOut();
        throw FirebaseAuthException(
          code: 'wrong-role',
          message:
              'This Google account is registered as ${existing.role.name}. Use the ${existing.role.name} app.',
        );
      }
      return existing;
    }

    final newCustomer = AppUser(
      id: user.uid,
      name: (user.displayName ?? '').trim(),
      role: UserRole.customer,
      phone: (user.phoneNumber ?? '').trim(),
      email: (user.email ?? '').trim().toLowerCase(),
      active: true,
      profileComplete: false,
      authProvider: 'google',
    );
    await docRef.set(_userToFirestoreMap(newCustomer, includePassword: false));
    return newCustomer;
  }

  /// Signs in a salaried worker with **Name + Password** via Firebase Auth.
  Future<AppUser> signInLabor({
    required String name,
    required String password,
  }) async {
    final email = laborEmailFromName(name);
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password.trim(),
    );
    final user = cred.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'missing-user',
        message: 'Unable to sign in.',
      );
    }
    final snap = await _db.collection('users').doc(user.uid).get();
    if (!snap.exists) {
      await signOut();
      throw FirebaseAuthException(
        code: 'profile-missing',
        message: 'Worker profile not found. Ask the Owner to add your account.',
      );
    }
    final appUser = AppUser.fromMap(_normalizeDoc(snap));
    if (appUser.role != UserRole.labor || !appUser.active) {
      await signOut();
      throw FirebaseAuthException(
        code: 'unauthorized-labor',
        message: 'This worker account is inactive or not authorized.',
      );
    }
    return appUser;
  }

  /// Loads the Firestore user document for an already-persisted Firebase Auth session.
  Future<AppUser?> fetchUserProfile(String uid) async {
    if (!isReady) return null;
    final snap = await _db.collection('users').doc(uid).get();
    if (!snap.exists) return null;
    return AppUser.fromMap(_normalizeDoc(snap));
  }

  /// Creates a Firebase Auth account for a new worker using a secondary
  /// [FirebaseApp] instance so the Owner stays signed in!
  /// Returns the new worker's Firebase Auth UID.
  Future<String> createLaborAuthAccount({
    required String name,
    required String password,
  }) async {
    const helperName = 'labor_admin_helper';
    FirebaseApp helperApp;
    try {
      helperApp = Firebase.app(helperName);
    } catch (_) {
      helperApp = await Firebase.initializeApp(
        name: helperName,
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final helperAuth = FirebaseAuth.instanceFor(app: helperApp);
    final cred = await helperAuth.createUserWithEmailAndPassword(
      email: laborEmailFromName(name),
      password: password.trim(),
    );
    final uid = cred.user!.uid;
    await helperAuth.signOut();
    return uid;
  }

  // --- Writes ---

  Map<String, dynamic> _userToFirestoreMap(
    AppUser user, {
    bool includePassword = false,
  }) {
    final map = user.toMap();
    if (!includePassword) {
      map.remove('password');
    }
    return map;
  }

  Future<void> saveUser(AppUser user) async {
    if (!isReady) return;
    await _db
        .collection('users')
        .doc(user.id)
        .set(_userToFirestoreMap(user, includePassword: false), SetOptions(merge: true));
  }

  Future<void> updateCustomerOnboarding({
    required String uid,
    required String name,
    required String phone,
  }) async {
    if (!isReady) return;
    await _db.collection('users').doc(uid).update({
      'name': name.trim(),
      'phone': phone.trim(),
      'profileComplete': true,
    });
  }

  Future<void> saveProduct(VisorProduct product) async {
    if (!isReady) return;
    await _db.collection('products').doc(product.id).set(product.toMap());
  }

  Future<void> saveCustomerRates(
    String customerId,
    Map<String, double> ratesByProductId,
  ) async {
    if (!isReady) return;
    await _db.collection('customer_rates').doc(customerId).set({
      'customerId': customerId,
      'rates': ratesByProductId,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> saveOrder(FactoryOrder order) async {
    if (!isReady) return;
    await _db.collection('orders').doc(order.id).set({
      ...order.toMap(),
      'createdAt': Timestamp.fromDate(order.createdAt),
    });
  }

  Future<void> saveChangeRequest(OrderChangeRequest req) async {
    if (!isReady) return;
    await _db.collection('order_change_requests').doc(req.id).set({
      ...req.toMap(),
      'createdAt': Timestamp.fromDate(req.createdAt),
    });
  }

  Future<void> saveInvoiceWithLedger(
    InvoiceBill bill, {
    FactoryOrder? linkedOrder,
    LedgerEntry? ledgerEntry,
  }) async {
    if (!isReady) return;
    final batch = _db.batch();
    batch.set(_db.collection('invoices').doc(bill.id), {
      ...bill.toMap(),
      'createdAt': Timestamp.fromDate(bill.createdAt),
    });
    if (linkedOrder != null) {
      batch.set(_db.collection('orders').doc(linkedOrder.id), {
        ...linkedOrder.toMap(),
        'createdAt': Timestamp.fromDate(linkedOrder.createdAt),
      });
    }
    final led = ledgerEntry ??
        LedgerEntry(
          id: 'led_${bill.id}',
          partyType: PartyType.customer,
          partyId: bill.customerId,
          entryType: LedgerEntryType.bill,
          amount: bill.totalAmount,
          isCharge: true,
          title: 'Sales Invoice ${bill.billNumber}',
          createdAt: bill.createdAt,
          refId: bill.id,
          notes: bill.notes,
        );
    batch.set(_db.collection('ledger_entries').doc(led.id), {
      ...led.toMap(),
      'createdAt': Timestamp.fromDate(led.createdAt),
    });
    await batch.commit();
  }

  Future<void> appendLedgerEntry(LedgerEntry entry) async {
    if (!isReady) return;
    await _db.collection('ledger_entries').doc(entry.id).set({
      ...entry.toMap(),
      'createdAt': Timestamp.fromDate(entry.createdAt),
    });
  }

  Future<void> submitWorkEntry(WorkEntry entry) async {
    if (!isReady) return;
    await _db.collection('work_entries').doc(entry.id).set({
      ...entry.toMap(),
      'createdAt': Timestamp.fromDate(entry.createdAt),
    });
  }

  // --- Role-scoped real-time streams (strictly match firestore.rules) ---

  Stream<List<AppUser>> streamAllUsers() => _db
      .collection('users')
      .snapshots()
      .map((s) => s.docs.map((d) => AppUser.fromMap(_normalizeDoc(d))).toList());

  Stream<AppUser?> streamUserDoc(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? AppUser.fromMap(_normalizeDoc(d)) : null);

  Stream<List<VisorProduct>> streamProducts() => _db
      .collection('products')
      .snapshots()
      .map((s) => s.docs.map((d) => VisorProduct.fromMap(_normalizeDoc(d))).toList());

  Stream<Map<String, Map<String, double>>> streamAllCustomerRates() => _db
      .collection('customer_rates')
      .snapshots()
      .map((s) {
        final out = <String, Map<String, double>>{};
        for (final doc in s.docs) {
          final data = doc.data();
          final rawRates = data['rates'];
          if (rawRates is Map) {
            out[doc.id] = rawRates.map(
              (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
            );
          }
        }
        return out;
      });

  Stream<Map<String, double>> streamCustomerRatesFor(String customerId) => _db
      .collection('customer_rates')
      .doc(customerId)
      .snapshots()
      .map((doc) {
        final rawRates = doc.data()?['rates'];
        if (rawRates is Map) {
          return rawRates.map(
            (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
          );
        }
        return <String, double>{};
      });

  Stream<List<FactoryOrder>> streamOrders({String? customerId}) {
    Query<Map<String, dynamic>> q = _db.collection('orders');
    if (customerId != null) {
      q = q.where('customerId', isEqualTo: customerId);
    }
    return q.snapshots().map((s) {
      final list =
          s.docs.map((d) => FactoryOrder.fromMap(_normalizeDoc(d))).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<OrderChangeRequest>> streamChangeRequests({String? customerId}) {
    Query<Map<String, dynamic>> q = _db.collection('order_change_requests');
    if (customerId != null) {
      q = q.where('customerId', isEqualTo: customerId);
    }
    return q.snapshots().map((s) {
      final list = s.docs
          .map((d) => OrderChangeRequest.fromMap(_normalizeDoc(d)))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<InvoiceBill>> streamInvoices({String? customerId}) {
    Query<Map<String, dynamic>> q = _db.collection('invoices');
    if (customerId != null) {
      q = q.where('customerId', isEqualTo: customerId);
    }
    return q.snapshots().map((s) {
      final list =
          s.docs.map((d) => InvoiceBill.fromMap(_normalizeDoc(d))).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<WorkEntry>> streamWorkEntries({String? laborId}) {
    Query<Map<String, dynamic>> q = _db.collection('work_entries');
    if (laborId != null) {
      q = q.where('laborId', isEqualTo: laborId);
    }
    return q.snapshots().map((s) {
      final list =
          s.docs.map((d) => WorkEntry.fromMap(_normalizeDoc(d))).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<LedgerEntry>> streamLedgerEntries({
    PartyType? partyType,
    String? partyId,
  }) {
    Query<Map<String, dynamic>> q = _db.collection('ledger_entries');
    if (partyType != null) {
      q = q.where('partyType', isEqualTo: partyType.name);
    }
    if (partyId != null) {
      q = q.where('partyId', isEqualTo: partyId);
    }
    return q.snapshots().map((s) {
      final list =
          s.docs.map((d) => LedgerEntry.fromMap(_normalizeDoc(d))).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }
}
