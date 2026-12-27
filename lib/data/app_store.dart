import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_strings.dart';
import '../models/models.dart';
import '../services/firestore_service.dart';

/// Shared state store for Owner, Labor (salary-based, Assembly & Cutting only),
/// and Customer (Google OAuth + profile onboarding + proper catalog).
///
/// Automatically connects to live **Firebase Auth + Cloud Firestore** whenever
/// `Firebase.initializeApp(...)` succeeds, and falls back to local demo data
/// in headless `flutter test` runs.
class AppStore extends ChangeNotifier {
  AppStore({bool autoLoad = true}) {
    if (isLiveFirebase) {
      isRestoringSession = autoLoad;
      if (autoLoad) {
        _loadLanguagePref();
        _restoreLiveSession();
      }
    } else {
      _seedDemoData();
      if (autoLoad) {
        loadFromDisk();
      }
    }
  }

  static const String adminEmail = 'swatantra.gupta001@gmail.com';
  static const String _storageKey = 'visor_factory_store_v5';
  static const String _langPrefKey = 'vishnu_app_language_code';

  AppLanguage _language = AppLanguage.en;
  AppLanguage get language => _language;

  Future<void> _loadLanguagePref() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_langPrefKey);
      if (saved != null && saved.isNotEmpty) {
        _language = AppLanguage.fromCode(saved);
        notifyListeners();
      }
    } catch (_) {
      // Ignore in headless unit tests.
    }
  }

  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_langPrefKey, lang.code);
    } catch (_) {
      // Ignore in headless unit tests.
    }
  }

  bool get isLiveFirebase => FirestoreService.instance.isReady;
  bool isRestoringSession = false;
  bool isSyncing = false;
  final List<StreamSubscription<dynamic>> _subs = [];

  final List<AppUser> _users = [];
  final List<VisorProduct> _products = [];
  final Map<String, Map<String, double>> _customerRates = {};
  final List<FactoryOrder> _orders = [];
  final List<OrderChangeRequest> _changeRequests = [];
  final List<InvoiceBill> _invoices = [];
  final List<WorkEntry> _workEntries = [];
  final List<LedgerEntry> _ledgerEntries = [];

  int _orderSeq = 104;
  int _billSeq = 203;
  int _idSeq = 1000;
  bool _loaded = false;

  // One-time persistent login sessions (Firebase Auth session in live mode;
  // SharedPreferences in local demo/test mode).
  bool ownerAuthenticated = false;
  String? ownerEmail;

  bool laborAuthenticated = false;
  String activeLaborId = 'lab_ramesh';

  bool customerAuthenticated = false;
  String? customerOAuthEmail;
  String activeCustomerId = 'cust_amit';

  bool get isLoaded => _loaded;

  String _nextId(String prefix) =>
      isLiveFirebase ? '${prefix}_${DateTime.now().microsecondsSinceEpoch}' : '${prefix}_${_idSeq++}';

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }

  void _cancelSubscriptions() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }

  void _clearCollections() {
    _users.clear();
    _products.clear();
    _customerRates.clear();
    _orders.clear();
    _changeRequests.clear();
    _invoices.clear();
    _workEntries.clear();
    _ledgerEntries.clear();
  }

  Future<void> _restoreLiveSession() async {
    try {
      final authUser = FirestoreService.instance.currentAuthUser;
      if (authUser == null) return;
      final profile = await FirestoreService.instance.fetchUserProfile(authUser.uid);
      if (profile == null) return;

      final email = (authUser.email ?? profile.email).trim().toLowerCase();
      if (profile.role == UserRole.owner && email == adminEmail.toLowerCase()) {
        ownerAuthenticated = true;
        ownerEmail = email;
        _upsertUser(profile);
        _startOwnerStreams();
      } else if (profile.role == UserRole.labor && profile.active) {
        laborAuthenticated = true;
        activeLaborId = profile.id;
        _upsertUser(profile);
        _startLaborStreams(profile.id);
      } else if (profile.role == UserRole.customer && profile.active) {
        customerAuthenticated = true;
        customerOAuthEmail = email;
        activeCustomerId = profile.id;
        _upsertUser(profile);
        _startCustomerStreams(profile.id);
      }
    } catch (e) {
      debugPrint('Firebase session restore failed: $e');
    } finally {
      isRestoringSession = false;
      _loaded = true;
      notifyListeners();
    }
  }

  void _upsertUser(AppUser user) {
    final idx = _users.indexWhere((u) => u.id == user.id);
    if (idx == -1) {
      _users.add(user);
    } else {
      _users[idx] = user;
    }
  }

  void _updateSeqsFromExisting() {
    for (final o in _orders) {
      final match = RegExp(r'ORD-(\d+)').firstMatch(o.orderNumber);
      final n = int.tryParse(match?.group(1) ?? '');
      if (n != null && n >= _orderSeq) _orderSeq = n + 1;
    }
    for (final b in _invoices) {
      final match = RegExp(r'(\d+)$').firstMatch(b.billNumber);
      final n = int.tryParse(match?.group(1) ?? '');
      if (n != null && n >= _billSeq) _billSeq = n + 1;
    }
  }

  void _startOwnerStreams() {
    _cancelSubscriptions();
    final fs = FirestoreService.instance;
    isSyncing = true;
    notifyListeners();

    _subs.addAll([
      fs.streamAllUsers().listen((list) {
        _users
          ..clear()
          ..addAll(list);
        isSyncing = false;
        notifyListeners();
      }),
      fs.streamProducts().listen((list) {
        _products
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
      fs.streamAllCustomerRates().listen((map) {
        _customerRates
          ..clear()
          ..addAll(map);
        notifyListeners();
      }),
      fs.streamOrders().listen((list) {
        _orders
          ..clear()
          ..addAll(list);
        _updateSeqsFromExisting();
        notifyListeners();
      }),
      fs.streamChangeRequests().listen((list) {
        _changeRequests
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
      fs.streamInvoices().listen((list) {
        _invoices
          ..clear()
          ..addAll(list);
        _updateSeqsFromExisting();
        notifyListeners();
      }),
      fs.streamWorkEntries().listen((list) {
        _workEntries
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
      fs.streamLedgerEntries().listen((list) {
        _ledgerEntries
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
    ]);
  }

  void _startLaborStreams(String laborId) {
    _cancelSubscriptions();
    final fs = FirestoreService.instance;
    isSyncing = true;
    notifyListeners();

    _subs.addAll([
      fs.streamUserDoc(laborId).listen((user) {
        if (user != null) _upsertUser(user);
        isSyncing = false;
        notifyListeners();
      }),
      fs.streamWorkEntries(laborId: laborId).listen((list) {
        _workEntries
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
      fs
          .streamLedgerEntries(partyType: PartyType.labor, partyId: laborId)
          .listen((list) {
        _ledgerEntries
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
    ]);
  }

  void _startCustomerStreams(String customerId) {
    _cancelSubscriptions();
    final fs = FirestoreService.instance;
    isSyncing = true;
    notifyListeners();

    _subs.addAll([
      fs.streamUserDoc(customerId).listen((user) {
        if (user != null) _upsertUser(user);
        isSyncing = false;
        notifyListeners();
      }),
      fs.streamProducts().listen((list) {
        _products
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
      fs.streamCustomerRatesFor(customerId).listen((rates) {
        _customerRates[customerId] = rates;
        notifyListeners();
      }),
      fs.streamOrders(customerId: customerId).listen((list) {
        _orders
          ..clear()
          ..addAll(list);
        _updateSeqsFromExisting();
        notifyListeners();
      }),
      fs.streamChangeRequests(customerId: customerId).listen((list) {
        _changeRequests
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
      fs.streamInvoices(customerId: customerId).listen((list) {
        _invoices
          ..clear()
          ..addAll(list);
        _updateSeqsFromExisting();
        notifyListeners();
      }),
      fs
          .streamLedgerEntries(partyType: PartyType.customer, partyId: customerId)
          .listen((list) {
        _ledgerEntries
          ..clear()
          ..addAll(list);
        notifyListeners();
      }),
    ]);
  }

  // --- Persistence ---

  Future<void> loadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_langPrefKey);
      if (savedLang != null && savedLang.isNotEmpty) {
        _language = AppLanguage.fromCode(savedLang);
      }
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _users
          ..clear()
          ..addAll((data['users'] as List<dynamic>)
              .map((e) => AppUser.fromMap(Map<String, dynamic>.from(e as Map))));
        _products
          ..clear()
          ..addAll((data['products'] as List<dynamic>).map(
              (e) => VisorProduct.fromMap(Map<String, dynamic>.from(e as Map))));
        _customerRates.clear();
        final rawRates = Map<String, dynamic>.from(data['customerRates'] as Map);
        for (final entry in rawRates.entries) {
          final inner = Map<String, dynamic>.from(entry.value as Map);
          _customerRates[entry.key] =
              inner.map((k, v) => MapEntry(k, (v as num).toDouble()));
        }
        _orders
          ..clear()
          ..addAll((data['orders'] as List<dynamic>).map(
              (e) => FactoryOrder.fromMap(Map<String, dynamic>.from(e as Map))));
        _changeRequests
          ..clear()
          ..addAll((data['changeRequests'] as List<dynamic>).map((e) =>
              OrderChangeRequest.fromMap(Map<String, dynamic>.from(e as Map))));
        _invoices
          ..clear()
          ..addAll((data['invoices'] as List<dynamic>).map(
              (e) => InvoiceBill.fromMap(Map<String, dynamic>.from(e as Map))));
        _workEntries
          ..clear()
          ..addAll((data['workEntries'] as List<dynamic>).map(
              (e) => WorkEntry.fromMap(Map<String, dynamic>.from(e as Map))));
        _ledgerEntries
          ..clear()
          ..addAll((data['ledgerEntries'] as List<dynamic>).map(
              (e) => LedgerEntry.fromMap(Map<String, dynamic>.from(e as Map))));
        _orderSeq = (data['orderSeq'] as num?)?.toInt() ?? _orderSeq;
        _billSeq = (data['billSeq'] as num?)?.toInt() ?? _billSeq;
        _idSeq = (data['idSeq'] as num?)?.toInt() ?? _idSeq;
        // Restore one-time persistent login sessions
        ownerAuthenticated = (data['ownerAuthenticated'] as bool?) ?? false;
        ownerEmail = data['ownerEmail'] as String?;
        laborAuthenticated = (data['laborAuthenticated'] as bool?) ?? false;
        activeLaborId = (data['activeLaborId'] as String?) ?? activeLaborId;
        customerAuthenticated = (data['customerAuthenticated'] as bool?) ?? false;
        customerOAuthEmail = data['customerOAuthEmail'] as String?;
        activeCustomerId = (data['activeCustomerId'] as String?) ?? activeCustomerId;
      }
    } catch (_) {
      // Keep demo data on parse failure.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> _saveToDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'users': _users.map((e) => e.toMap()).toList(),
        'products': _products.map((e) => e.toMap()).toList(),
        'customerRates': _customerRates,
        'orders': _orders.map((e) => e.toMap()).toList(),
        'changeRequests': _changeRequests.map((e) => e.toMap()).toList(),
        'invoices': _invoices.map((e) => e.toMap()).toList(),
        'workEntries': _workEntries.map((e) => e.toMap()).toList(),
        'ledgerEntries': _ledgerEntries.map((e) => e.toMap()).toList(),
        'orderSeq': _orderSeq,
        'billSeq': _billSeq,
        'idSeq': _idSeq,
        'ownerAuthenticated': ownerAuthenticated,
        'ownerEmail': ownerEmail,
        'laborAuthenticated': laborAuthenticated,
        'activeLaborId': activeLaborId,
        'customerAuthenticated': customerAuthenticated,
        'customerOAuthEmail': customerOAuthEmail,
        'activeCustomerId': activeCustomerId,
      });
      await prefs.setString(_storageKey, payload);
    } catch (_) {
      // Ignore in headless unit tests.
    }
  }

  Future<void> resetDemoData() async {
    _users.clear();
    _products.clear();
    _customerRates.clear();
    _orders.clear();
    _changeRequests.clear();
    _invoices.clear();
    _workEntries.clear();
    _ledgerEntries.clear();
    _orderSeq = 104;
    _billSeq = 203;
    _idSeq = 1000;
    ownerAuthenticated = false;
    ownerEmail = null;
    laborAuthenticated = false;
    activeLaborId = 'lab_ramesh';
    activeCustomerId = 'cust_amit';
    customerAuthenticated = false;
    customerOAuthEmail = null;
    _seedDemoData();
    await _saveToDisk();
    notifyListeners();
  }

  void _commit() {
    if (!isLiveFirebase) {
      _saveToDisk();
    }
    notifyListeners();
  }

  String _formatAuthError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'user-not-found':
        case 'invalid-credential':
        case 'wrong-password':
          return 'Invalid worker name or password.';
        case 'email-already-in-use':
          return 'A worker with that name already exists.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        case 'cancelled':
          return 'Google sign-in was cancelled.';
        default:
          return e.message ?? 'Authentication failed (${e.code}).';
      }
    }
    return e.toString().replaceFirst('Exception: ', '');
  }

  // --- Owner Google OAuth (strictly restricted to adminEmail) ---

  /// Local/test synchronous owner sign-in.
  String? signInOwnerWithGoogle({required String email}) {
    final normalized = email.trim().toLowerCase();
    if (normalized != adminEmail.toLowerCase()) {
      return 'Access denied. Only $adminEmail can sign in as Owner.';
    }
    ownerEmail = normalized;
    ownerAuthenticated = true;
    _commit();
    return null;
  }

  /// Live Firebase Google OAuth owner sign-in.
  Future<String?> signInOwnerWithGoogleLive() async {
    try {
      final owner = await FirestoreService.instance.signInOwnerWithGoogle();
      ownerEmail = owner.email;
      ownerAuthenticated = true;
      _upsertUser(owner);
      _startOwnerStreams();
      notifyListeners();
      return null;
    } catch (e) {
      return _formatAuthError(e);
    }
  }

  Future<void> signOutOwner() async {
    ownerAuthenticated = false;
    ownerEmail = null;
    if (isLiveFirebase) {
      _cancelSubscriptions();
      _clearCollections();
      await FirestoreService.instance.signOut();
    }
    _commit();
  }

  // --- Labor Name + Password Login (one-time persistent) ---

  /// Local/test synchronous labor sign-in.
  String? signInLabor({
    required String name,
    required String password,
  }) {
    final cleanName = name.trim().toLowerCase();
    final cleanPass = password.trim();
    if (cleanName.isEmpty || cleanPass.isEmpty) {
      return 'Please enter your name and password.';
    }
    for (final w in workers) {
      if (w.name.toLowerCase() == cleanName && w.password == cleanPass && w.active) {
        activeLaborId = w.id;
        laborAuthenticated = true;
        _commit();
        return null;
      }
    }
    return 'Invalid worker name or password.';
  }

  /// Live Firebase Auth labor sign-in (Name + Password).
  Future<String?> signInLaborLive({
    required String name,
    required String password,
  }) async {
    if (name.trim().isEmpty || password.trim().isEmpty) {
      return 'Please enter your name and password.';
    }
    try {
      final worker = await FirestoreService.instance.signInLabor(
        name: name,
        password: password,
      );
      activeLaborId = worker.id;
      laborAuthenticated = true;
      _upsertUser(worker);
      _startLaborStreams(worker.id);
      notifyListeners();
      return null;
    } catch (e) {
      return _formatAuthError(e);
    }
  }

  Future<void> signOutLabor() async {
    laborAuthenticated = false;
    if (isLiveFirebase) {
      _cancelSubscriptions();
      _clearCollections();
      await FirestoreService.instance.signOut();
    }
    _commit();
  }

  // --- Customer Google OAuth & Profile Onboarding (one-time persistent) ---

  /// Local/test synchronous customer Google sign-in.
  AppUser signInCustomerWithGoogle({required String email}) {
    final normalized = email.trim().toLowerCase();
    customerOAuthEmail = normalized;
    customerAuthenticated = true;

    for (final u in customers) {
      if (u.email.toLowerCase() == normalized) {
        activeCustomerId = u.id;
        _commit();
        return u;
      }
    }

    final newCustomer = AppUser(
      id: _nextId('cust'),
      name: '',
      role: UserRole.customer,
      phone: '',
      email: normalized,
      profileComplete: false,
      authProvider: 'google',
    );
    _users.add(newCustomer);
    _customerRates[newCustomer.id] = {
      for (final p in _products) p.id: p.defaultRate,
    };
    activeCustomerId = newCustomer.id;
    _commit();
    return newCustomer;
  }

  /// Live Firebase Google OAuth customer sign-in.
  /// Returns null on success, or an error string.
  Future<String?> signInCustomerWithGoogleLive() async {
    try {
      final customer = await FirestoreService.instance.signInCustomerWithGoogle();
      customerOAuthEmail = customer.email;
      customerAuthenticated = true;
      activeCustomerId = customer.id;
      _upsertUser(customer);
      _startCustomerStreams(customer.id);
      notifyListeners();
      return null;
    } catch (e) {
      return _formatAuthError(e);
    }
  }

  void completeCustomerProfile({
    required String customerId,
    required String name,
    required String phone,
  }) {
    final idx = _users.indexWhere((u) => u.id == customerId);
    if (idx == -1) return;
    _users[idx] = _users[idx].copyWith(
      name: name.trim(),
      phone: phone.trim(),
      profileComplete: true,
    );
    if (isLiveFirebase) {
      FirestoreService.instance.updateCustomerOnboarding(
        uid: customerId,
        name: name,
        phone: phone,
      );
    }
    _commit();
  }

  Future<void> signOutCustomer() async {
    customerAuthenticated = false;
    customerOAuthEmail = null;
    if (isLiveFirebase) {
      _cancelSubscriptions();
      _clearCollections();
      await FirestoreService.instance.signOut();
    }
    _commit();
  }

  void setActiveLabor(String laborId) {
    if (userById(laborId)?.role != UserRole.labor) return;
    activeLaborId = laborId;
    notifyListeners();
  }

  void setActiveCustomer(String customerId) {
    if (userById(customerId)?.role != UserRole.customer) return;
    activeCustomerId = customerId;
    customerOAuthEmail = userById(customerId)?.email;
    customerAuthenticated = true;
    notifyListeners();
  }

  // --- Read helpers ---

  List<AppUser> get customers =>
      _users.where((u) => u.role == UserRole.customer).toList();

  List<AppUser> get workers =>
      _users.where((u) => u.role == UserRole.labor).toList();

  AppUser? userById(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }

  List<VisorProduct> get products => List.unmodifiable(_products);

  List<String> get productCategories {
    final set = <String>{'All', ...VisorProduct.categories};
    for (final p in _products) {
      if (p.category.trim().isNotEmpty) {
        set.add(p.category);
      }
    }
    return set.toList();
  }

  List<VisorProduct> get lowStockProducts =>
      _products.where((p) => p.isLowStock).toList();

  List<FactoryOrder> get allOrders => List.unmodifiable(_orders);

  List<FactoryOrder> ordersForCustomer(String customerId) =>
      _orders.where((o) => o.customerId == customerId).toList();

  List<OrderChangeRequest> get allChangeRequests =>
      List.unmodifiable(_changeRequests);

  List<OrderChangeRequest> get pendingChangeRequests =>
      _changeRequests.where((r) => r.status == EntryStatus.pending).toList();

  List<InvoiceBill> get allInvoices => List.unmodifiable(_invoices);

  List<InvoiceBill> invoicesForCustomer(String customerId) =>
      _invoices.where((b) => b.customerId == customerId).toList();

  List<WorkEntry> get allWorkEntries => List.unmodifiable(_workEntries);

  List<WorkEntry> get pendingWorkEntries =>
      _workEntries.where((w) => w.status == EntryStatus.pending).toList();

  List<WorkEntry> workEntriesForLabor(String laborId) =>
      _workEntries.where((w) => w.laborId == laborId).toList();

  double rateForCustomer(String customerId, String productId) {
    final map = _customerRates[customerId];
    if (map != null && map.containsKey(productId)) {
      return map[productId]!;
    }
    for (final p in _products) {
      if (p.id == productId) return p.defaultRate;
    }
    return 0;
  }

  Map<String, double> ratesMapForCustomer(String customerId) {
    return {
      for (final p in _products) p.id: rateForCustomer(customerId, p.id),
    };
  }

  List<LedgerEntry> ledgerForParty(PartyType type, String partyId) {
    final list = _ledgerEntries
        .where((e) => e.partyType == type && e.partyId == partyId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// ERPNext-style running balance ledger (newest first with accurate cumulative balance).
  List<LedgerRowWithBalance> ledgerRowsWithBalance(PartyType type, String partyId) {
    final asc = _ledgerEntries
        .where((e) => e.partyType == type && e.partyId == partyId)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    double balance = 0;
    final rows = <LedgerRowWithBalance>[];
    for (final entry in asc) {
      balance += entry.isCharge ? entry.amount : -entry.amount;
      rows.add(LedgerRowWithBalance(entry: entry, runningBalance: balance));
    }
    return rows.reversed.toList();
  }

  LedgerSummary summaryForParty(PartyType type, String partyId) {
    double charged = 0;
    double paid = 0;
    for (final e in _ledgerEntries) {
      if (e.partyType == type && e.partyId == partyId) {
        if (e.isCharge) {
          charged += e.amount;
        } else {
          paid += e.amount;
        }
      }
    }
    return LedgerSummary(totalCharged: charged, totalPaid: paid);
  }

  double get totalCustomerReceivable => customers.fold<double>(
        0,
        (sum, c) => sum + summaryForParty(PartyType.customer, c.id).balanceDue,
      );

  double get totalLaborPayable => workers.fold<double>(
        0,
        (sum, w) => sum + summaryForParty(PartyType.labor, w.id).balanceDue,
      );

  int get totalTodayPieces => _workEntries
      .where((w) {
        final now = DateTime.now();
        return w.createdAt.year == now.year &&
            w.createdAt.month == now.month &&
            w.createdAt.day == now.day;
      })
      .fold<int>(0, (sum, w) => sum + w.netGoodQty);

  // --- Owner actions: Products & Stock ---

  VisorProduct addProduct({
    required String name,
    required String sku,
    required String category,
    required double defaultRate,
    required int stockQty,
    String description = '',
    String imageBase64 = '',
    int colorHex = 0xFF1E3A8A,
    int lowStockThreshold = 100,
  }) {
    final product = VisorProduct(
      id: _nextId('p'),
      name: name.trim(),
      sku: sku.trim().isEmpty
          ? 'VSR-${_idSeq.toString().padLeft(3, '0')}'
          : sku.trim().toUpperCase(),
      category: category.trim().isEmpty ? 'Local Visor' : category.trim(),
      unit: 'pcs',
      defaultRate: defaultRate,
      stockQty: stockQty,
      description: description.trim(),
      imageBase64: imageBase64.trim(),
      colorHex: colorHex,
      lowStockThreshold: lowStockThreshold,
    );
    _products.add(product);
    for (final c in customers) {
      _customerRates.putIfAbsent(c.id, () => {})[product.id] = product.defaultRate;
    }
    FirestoreService.instance.saveProduct(product);
    _commit();
    return product;
  }

  void adjustProductStock(String productId, int newQty) {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx == -1) return;
    _products[idx] = _products[idx].copyWith(stockQty: newQty.clamp(0, 9999999));
    FirestoreService.instance.saveProduct(_products[idx]);
    _commit();
  }

  void updateProduct({
    required String productId,
    required String name,
    required String category,
    required double defaultRate,
    required int stockQty,
    String description = '',
    String imageBase64 = '',
  }) {
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx == -1) return;
    _products[idx] = _products[idx].copyWith(
      name: name.trim(),
      category: category.trim(),
      defaultRate: defaultRate,
      stockQty: stockQty.clamp(0, 9999999),
      description: description.trim(),
      imageBase64: imageBase64.trim(),
    );
    FirestoreService.instance.saveProduct(_products[idx]);
    _commit();
  }

  // --- Owner actions: Customers & Salary Workers ---

  void addCustomer({
    required String name,
    required String phone,
    String email = '',
  }) {
    final id = _nextId('cust');
    final customer = AppUser(
      id: id,
      name: name.trim(),
      role: UserRole.customer,
      phone: phone.trim(),
      email: email.trim(),
      profileComplete: true,
    );
    _users.add(customer);
    final initialRates = {for (final p in _products) p.id: p.defaultRate};
    _customerRates[id] = initialRates;
    FirestoreService.instance.saveUser(customer);
    FirestoreService.instance.saveCustomerRates(id, initialRates);
    _commit();
  }

  void updateCustomerRates(String customerId, Map<String, double> rates) {
    _customerRates[customerId] = Map<String, double>.from(rates);
    FirestoreService.instance.saveCustomerRates(customerId, rates);
    _commit();
  }

  void setSingleCustomerRate(String customerId, String productId, double rate) {
    final map = Map<String, double>.from(ratesMapForCustomer(customerId));
    map[productId] = rate;
    _customerRates[customerId] = map;
    FirestoreService.instance.saveCustomerRates(customerId, map);
    _commit();
  }

  void resetSingleCustomerRate(String customerId, String productId) {
    VisorProduct? product;
    for (final p in _products) {
      if (p.id == productId) {
        product = p;
        break;
      }
    }
    if (product == null) return;
    setSingleCustomerRate(customerId, productId, product.defaultRate);
  }

  List<VisorProduct> customRatedProductsForCustomer(String customerId) {
    final map = _customerRates[customerId];
    if (map == null) return const [];
    return _products.where((p) {
      final rate = map[p.id];
      return rate != null && rate != p.defaultRate;
    }).toList();
  }

  void addWorker({
    required String name,
    required String phone,
    required double monthlySalary,
    LaborWorkScope assignedWork = LaborWorkScope.both,
    String password = '',
  }) {
    final cleanName = name.trim();
    final fallbackPass =
        '${cleanName.split(' ').first.toLowerCase()}123';
    final worker = AppUser(
      id: _nextId('lab'),
      name: cleanName,
      role: UserRole.labor,
      phone: phone.trim(),
      password: password.trim().isEmpty ? fallbackPass : password.trim(),
      monthlySalary: monthlySalary,
      assignedWork: assignedWork,
      authProvider: 'password',
    );
    _users.add(worker);
    FirestoreService.instance.saveUser(worker);
    _commit();
  }

  /// Creates a salaried worker with a real Firebase Auth login (Name + Password)
  /// without signing out the Owner. Returns null on success or an error message.
  Future<String?> addWorkerLive({
    required String name,
    required String phone,
    required double monthlySalary,
    LaborWorkScope assignedWork = LaborWorkScope.both,
    String password = '',
  }) async {
    final cleanName = name.trim();
    final fallbackPass =
        '${cleanName.split(' ').first.toLowerCase()}123';
    final effectivePass = password.trim().isEmpty ? fallbackPass : password.trim();
    if (effectivePass.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    if (!isLiveFirebase) {
      addWorker(
        name: cleanName,
        phone: phone,
        monthlySalary: monthlySalary,
        assignedWork: assignedWork,
        password: effectivePass,
      );
      return null;
    }
    try {
      final uid = await FirestoreService.instance.createLaborAuthAccount(
        name: cleanName,
        password: effectivePass,
      );
      final worker = AppUser(
        id: uid,
        name: cleanName,
        role: UserRole.labor,
        phone: phone.trim(),
        email: FirestoreService.laborEmailFromName(cleanName),
        monthlySalary: monthlySalary,
        assignedWork: assignedWork,
        authProvider: 'password',
      );
      _upsertUser(worker);
      await FirestoreService.instance.saveUser(worker);
      notifyListeners();
      return null;
    } catch (e) {
      return _formatAuthError(e);
    }
  }

  void updateWorkerPassword(String laborId, String newPassword) {
    final idx = _users.indexWhere((u) => u.id == laborId);
    if (idx == -1 || newPassword.trim().isEmpty) return;
    _users[idx] = _users[idx].copyWith(password: newPassword.trim());
    _commit();
  }

  void updateWorkerWorkScope(String laborId, LaborWorkScope scope) {
    final idx = _users.indexWhere((u) => u.id == laborId);
    if (idx == -1) return;
    _users[idx] = _users[idx].copyWith(assignedWork: scope);
    FirestoreService.instance.saveUser(_users[idx]);
    _commit();
  }

  /// Owner credits monthly salary (+) into a salary-based worker's ledger.
  void creditMonthlySalary({
    required String laborId,
    required double amount,
    String monthLabel = '',
    String notes = '',
  }) {
    if (amount <= 0) return;
    final entry = LedgerEntry(
      id: _nextId('sal'),
      partyType: PartyType.labor,
      partyId: laborId,
      entryType: LedgerEntryType.salary,
      amount: amount,
      isCharge: true,
      title: monthLabel.isEmpty ? 'Monthly Salary' : 'Salary — $monthLabel',
      createdAt: DateTime.now(),
      notes: notes,
    );
    _ledgerEntries.insert(0, entry);
    FirestoreService.instance.appendLedgerEntry(entry);
    _commit();
  }

  // --- Owner actions: Bill Creation (Auto-creates linked Order by default!) ---

  InvoiceBill createAndSendImageBill({
    required String customerId,
    required List<OrderLineItem> items,
    String notes = '',
    bool createOrder = true,
    bool includePreviousBalance = false,
  }) {
    final customer = userById(customerId)!;
    final previousDue = includePreviousBalance
        ? summaryForParty(PartyType.customer, customerId).balanceDue
        : 0.0;
    final billNumber = 'INV-2026-${(_billSeq++).toString().padLeft(4, '0')}';
    final now = DateTime.now();

    String linkedOrderNumber = '';
    FactoryOrder? linkedOrder;
    if (createOrder) {
      linkedOrder = FactoryOrder(
        id: _nextId('ord'),
        orderNumber: 'ORD-${_orderSeq++}',
        customerId: customerId,
        customerName: customer.name,
        items: items,
        status: OrderStatus.approved,
        createdAt: now,
        notes: notes.isEmpty ? 'Created with bill $billNumber' : notes,
        linkedBillNumber: billNumber,
      );
      _orders.insert(0, linkedOrder);
      linkedOrderNumber = linkedOrder.orderNumber;
    }

    final bill = InvoiceBill(
      id: _nextId('inv'),
      billNumber: billNumber,
      customerId: customerId,
      customerName: customer.name,
      customerPhone: customer.phone,
      customerEmail: customer.email,
      items: items,
      createdAt: now,
      notes: notes,
      previousBalance: previousDue,
      linkedOrderNumber: linkedOrderNumber,
    );

    final ledEntry = LedgerEntry(
      id: 'led_${bill.id}',
      partyType: PartyType.customer,
      partyId: customerId,
      entryType: LedgerEntryType.bill,
      amount: bill.totalAmount,
      isCharge: true,
      title: 'Sales Invoice $billNumber',
      createdAt: now,
      refId: bill.id,
      notes: linkedOrderNumber.isEmpty
          ? '${bill.totalPieces} pcs'
          : '${bill.totalPieces} pcs · $linkedOrderNumber',
    );

    _invoices.insert(0, bill);
    _ledgerEntries.insert(0, ledEntry);
    FirestoreService.instance.saveInvoiceWithLedger(
      bill,
      linkedOrder: linkedOrder,
      ledgerEntry: ledEntry,
    );
    _commit();
    return bill;
  }

  // --- Partial Payments & Advances ---

  void recordCustomerPayment({
    required String customerId,
    required double amount,
    required PaymentMode mode,
    String notes = '',
  }) {
    if (amount <= 0) return;
    final entry = LedgerEntry(
      id: _nextId('cpay'),
      partyType: PartyType.customer,
      partyId: customerId,
      entryType: LedgerEntryType.payment,
      amount: amount,
      isCharge: false,
      title: 'Payment Received (${mode.name.toUpperCase()})',
      createdAt: DateTime.now(),
      paymentMode: mode,
      notes: notes,
    );
    _ledgerEntries.insert(0, entry);
    FirestoreService.instance.appendLedgerEntry(entry);
    _commit();
  }

  void recordLaborPayment({
    required String laborId,
    required double amount,
    required PaymentMode mode,
    bool isAdvance = false,
    String notes = '',
  }) {
    if (amount <= 0) return;
    final entry = LedgerEntry(
      id: _nextId('lpay'),
      partyType: PartyType.labor,
      partyId: laborId,
      entryType: isAdvance ? LedgerEntryType.advance : LedgerEntryType.payment,
      amount: amount,
      isCharge: false,
      title: isAdvance
          ? 'Advance Paid (${mode.name.toUpperCase()})'
          : 'Salary Paid (${mode.name.toUpperCase()})',
      createdAt: DateTime.now(),
      paymentMode: mode,
      notes: notes,
    );
    _ledgerEntries.insert(0, entry);
    FirestoreService.instance.appendLedgerEntry(entry);
    _commit();
  }

  // --- Orders (Created by Customer OR Owner) ---

  FactoryOrder placeOrder({
    required String customerId,
    required List<OrderLineItem> items,
    String notes = '',
    OrderStatus initialStatus = OrderStatus.newOrder,
  }) {
    final customer = userById(customerId)!;
    final order = FactoryOrder(
      id: _nextId('ord'),
      orderNumber: 'ORD-${_orderSeq++}',
      customerId: customerId,
      customerName: customer.name,
      items: items,
      status: initialStatus,
      createdAt: DateTime.now(),
      notes: notes,
    );
    _orders.insert(0, order);
    FirestoreService.instance.saveOrder(order);
    _commit();
    return order;
  }

  void updateOrderStatus(
    String orderId,
    OrderStatus newStatus, {
    String? dispatchInfo,
  }) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    _orders[idx] = _orders[idx].copyWith(
      status: newStatus,
      dispatchInfo: dispatchInfo,
    );
    FirestoreService.instance.saveOrder(_orders[idx]);
    _commit();
  }

  bool submitChangeRequest({
    required String orderId,
    required String customerId,
    required String requestedChange,
  }) {
    final order = _orders.firstWhere((o) => o.id == orderId);
    if (!order.canRequestChange || requestedChange.trim().isEmpty) {
      return false;
    }
    final customer = userById(customerId)!;
    final req = OrderChangeRequest(
      id: _nextId('chg'),
      orderId: orderId,
      orderNumber: order.orderNumber,
      customerId: customerId,
      customerName: customer.name,
      requestedChange: requestedChange.trim(),
      status: EntryStatus.pending,
      createdAt: DateTime.now(),
    );
    _changeRequests.insert(0, req);
    FirestoreService.instance.saveChangeRequest(req);
    _commit();
    return true;
  }

  void resolveChangeRequest(String requestId, bool approve) {
    final idx = _changeRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) return;
    _changeRequests[idx] = _changeRequests[idx].copyWith(
      status: approve ? EntryStatus.approved : EntryStatus.rejected,
    );
    FirestoreService.instance.saveChangeRequest(_changeRequests[idx]);
    _commit();
  }

  // --- Labor Daily Production Work (Strictly Assembly & Cutting) ---

  WorkEntry submitWorkEntry({
    required String laborId,
    required String stage,
    required int qty,
    int rejectedQty = 0,
    String notes = '',
  }) {
    final worker = userById(laborId)!;
    if (!WorkEntry.allowedStages.contains(stage) ||
        !worker.assignedWork.allowedStages.contains(stage)) {
      throw ArgumentError(
        '${worker.name} is assigned only to: ${worker.assignedWork.label}.',
      );
    }
    final entry = WorkEntry(
      id: _nextId('wrk'),
      laborId: laborId,
      laborName: worker.name,
      stage: stage,
      qty: qty,
      rejectedQty: rejectedQty,
      status: EntryStatus.pending,
      createdAt: DateTime.now(),
      notes: notes,
    );
    _workEntries.insert(0, entry);
    FirestoreService.instance.submitWorkEntry(entry);
    _commit();
    return entry;
  }

  /// Approving logs verified production output (salary is credited monthly, not per piece).
  void reviewWorkEntry(String entryId, bool approve) {
    final idx = _workEntries.indexWhere((w) => w.id == entryId);
    if (idx == -1) return;
    final existing = _workEntries[idx];
    if (existing.status != EntryStatus.pending) return;

    _workEntries[idx] = existing.copyWith(
      status: approve ? EntryStatus.approved : EntryStatus.rejected,
    );
    FirestoreService.instance.submitWorkEntry(_workEntries[idx]);
    _commit();
  }

  // --- Seed Realistic Demo Data ---

  void _seedDemoData() {
    final now = DateTime.now();

    _users.addAll([
      const AppUser(
        id: 'owner_1',
        name: 'Factory Owner',
        role: UserRole.owner,
        phone: '+91 98100 00001',
        email: adminEmail,
        authProvider: 'google',
      ),
      const AppUser(
        id: 'lab_ramesh',
        name: 'Ramesh Kumar',
        role: UserRole.labor,
        phone: '+91 98111 22334',
        password: 'ramesh123',
        monthlySalary: 16000,
        assignedWork: LaborWorkScope.cutting,
        authProvider: 'password',
      ),
      const AppUser(
        id: 'lab_suresh',
        name: 'Suresh Yadav',
        role: UserRole.labor,
        phone: '+91 98222 33445',
        password: 'suresh123',
        monthlySalary: 14500,
        assignedWork: LaborWorkScope.assembly,
        authProvider: 'password',
      ),
      const AppUser(
        id: 'cust_amit',
        name: 'Amit Traders',
        role: UserRole.customer,
        phone: '+91 98765 43210',
        email: 'amit.traders@gmail.com',
        authProvider: 'google',
      ),
      const AppUser(
        id: 'cust_sharma',
        name: 'Sharma Auto Parts',
        role: UserRole.customer,
        phone: '+91 98123 45678',
        email: 'sharma.auto@gmail.com',
        authProvider: 'google',
      ),
    ]);

    _products.addAll([
      const VisorProduct(
        id: 'p_clear',
        name: 'Clear Visor (Standard)',
        sku: 'VSR-CLR-01',
        category: 'Local Visor',
        unit: 'pcs',
        defaultRate: 45,
        stockQty: 620,
        description: 'Scratch-resistant crystal clear local visor shield.',
        colorHex: 0xFF64748B,
      ),
      const VisorProduct(
        id: 'p_smoke',
        name: 'Smoke Tinted Visor',
        sku: 'VSR-SMK-02',
        category: 'Local Visor',
        unit: 'pcs',
        defaultRate: 58,
        stockQty: 240,
        description: 'Daytime glare protection with smooth curved edge.',
        colorHex: 0xFF1E293B,
      ),
      const VisorProduct(
        id: 'p_antifog',
        name: 'Anti-Fog Coated Visor',
        sku: 'VSR-AFG-03',
        category: 'PC Visor',
        unit: 'pcs',
        defaultRate: 72,
        stockQty: 80,
        lowStockThreshold: 120,
        description: 'Polycarbonate visor with anti-fog film for monsoon rides.',
        colorHex: 0xFF0284C7,
      ),
      const VisorProduct(
        id: 'p_rainbow',
        name: 'Rainbow Mirror Visor',
        sku: 'VSR-RNB-04',
        category: 'PC Visor',
        unit: 'pcs',
        defaultRate: 95,
        stockQty: 150,
        description: 'Polycarbonate UV400 iridescent mirror visor.',
        colorHex: 0xFF7C3AED,
      ),
    ]);

    _customerRates['cust_amit'] = {
      'p_clear': 42,
      'p_smoke': 54,
      'p_antifog': 68,
      'p_rainbow': 88,
    };
    _customerRates['cust_sharma'] = {
      'p_clear': 46,
      'p_smoke': 58,
      'p_antifog': 74,
      'p_rainbow': 95,
    };

    _orders.addAll([
      FactoryOrder(
        id: 'ord_103',
        orderNumber: 'ORD-103',
        customerId: 'cust_amit',
        customerName: 'Amit Traders',
        items: const [
          OrderLineItem(
            productId: 'p_clear',
            productName: 'Clear Visor (Standard)',
            sku: 'VSR-CLR-01',
            qty: 300,
            rate: 42,
          ),
          OrderLineItem(
            productId: 'p_smoke',
            productName: 'Smoke Tinted Visor',
            sku: 'VSR-SMK-02',
            qty: 100,
            rate: 54,
          ),
        ],
        status: OrderStatus.inProduction,
        createdAt: now.subtract(const Duration(days: 1)),
        notes: 'Pack 50 pcs per box.',
      ),
      FactoryOrder(
        id: 'ord_102',
        orderNumber: 'ORD-102',
        customerId: 'cust_sharma',
        customerName: 'Sharma Auto Parts',
        items: const [
          OrderLineItem(
            productId: 'p_antifog',
            productName: 'Anti-Fog Coated Visor',
            sku: 'VSR-AFG-03',
            qty: 120,
            rate: 74,
          ),
        ],
        status: OrderStatus.dispatched,
        createdAt: now.subtract(const Duration(days: 5)),
        dispatchInfo: 'Tempo UP-16-AB-4421 · Sent 18 Dec',
        linkedBillNumber: 'INV-2026-0202',
      ),
      FactoryOrder(
        id: 'ord_101',
        orderNumber: 'ORD-101',
        customerId: 'cust_amit',
        customerName: 'Amit Traders',
        items: const [
          OrderLineItem(
            productId: 'p_clear',
            productName: 'Clear Visor (Standard)',
            sku: 'VSR-CLR-01',
            qty: 500,
            rate: 42,
          ),
        ],
        status: OrderStatus.dispatched,
        createdAt: now.subtract(const Duration(days: 38)),
        dispatchInfo: 'Transport LR #8821 · Delivered',
        linkedBillNumber: 'INV-2026-0201',
      ),
    ]);

    _changeRequests.add(
      OrderChangeRequest(
        id: 'chg_1',
        orderId: 'ord_103',
        orderNumber: 'ORD-103',
        customerId: 'cust_amit',
        customerName: 'Amit Traders',
        requestedChange:
            'Increase Clear Visor from 300 to 350 pcs before dispatch.',
        status: EntryStatus.pending,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
    );

    _invoices.addAll([
      InvoiceBill(
        id: 'inv_202',
        billNumber: 'INV-2026-0202',
        customerId: 'cust_sharma',
        customerName: 'Sharma Auto Parts',
        customerPhone: '+91 98123 45678',
        customerEmail: 'sharma.auto@gmail.com',
        items: const [
          OrderLineItem(
            productId: 'p_antifog',
            productName: 'Anti-Fog Coated Visor',
            sku: 'VSR-AFG-03',
            qty: 120,
            rate: 74,
          ),
        ],
        createdAt: now.subtract(const Duration(days: 5)),
        linkedOrderNumber: 'ORD-102',
      ),
      InvoiceBill(
        id: 'inv_201',
        billNumber: 'INV-2026-0201',
        customerId: 'cust_amit',
        customerName: 'Amit Traders',
        customerPhone: '+91 98765 43210',
        customerEmail: 'amit.traders@gmail.com',
        items: const [
          OrderLineItem(
            productId: 'p_clear',
            productName: 'Clear Visor (Standard)',
            sku: 'VSR-CLR-01',
            qty: 500,
            rate: 42,
          ),
        ],
        createdAt: now.subtract(const Duration(days: 38)),
        notes: 'Balance payable in installments.',
        linkedOrderNumber: 'ORD-101',
      ),
    ]);

    _workEntries.addAll([
      WorkEntry(
        id: 'wrk_1',
        laborId: 'lab_ramesh',
        laborName: 'Ramesh Kumar',
        stage: 'Cutting',
        qty: 300,
        rejectedQty: 10,
        status: EntryStatus.pending,
        createdAt: now.subtract(const Duration(hours: 2)),
        notes: 'Clear visor sheet batch',
      ),
      WorkEntry(
        id: 'wrk_2',
        laborId: 'lab_ramesh',
        laborName: 'Ramesh Kumar',
        stage: 'Assembly',
        qty: 420,
        rejectedQty: 8,
        status: EntryStatus.approved,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      WorkEntry(
        id: 'wrk_3',
        laborId: 'lab_suresh',
        laborName: 'Suresh Yadav',
        stage: 'Assembly',
        qty: 350,
        rejectedQty: 0,
        status: EntryStatus.approved,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ]);

    _ledgerEntries.addAll([
      LedgerEntry(
        id: 'led_inv_201',
        partyType: PartyType.customer,
        partyId: 'cust_amit',
        entryType: LedgerEntryType.bill,
        amount: 21000,
        isCharge: true,
        title: 'Sales Invoice INV-2026-0201',
        createdAt: now.subtract(const Duration(days: 38)),
        refId: 'inv_201',
        notes: '500 pcs · ORD-101',
      ),
      LedgerEntry(
        id: 'led_cpay_1',
        partyType: PartyType.customer,
        partyId: 'cust_amit',
        entryType: LedgerEntryType.payment,
        amount: 10000,
        isCharge: false,
        title: 'Payment Received (UPI)',
        createdAt: now.subtract(const Duration(days: 22)),
        paymentMode: PaymentMode.upi,
        notes: 'First installment',
      ),
      LedgerEntry(
        id: 'led_inv_202',
        partyType: PartyType.customer,
        partyId: 'cust_sharma',
        entryType: LedgerEntryType.bill,
        amount: 8880,
        isCharge: true,
        title: 'Sales Invoice INV-2026-0202',
        createdAt: now.subtract(const Duration(days: 5)),
        refId: 'inv_202',
        notes: '120 pcs · ORD-102',
      ),
      LedgerEntry(
        id: 'led_cpay_2',
        partyType: PartyType.customer,
        partyId: 'cust_sharma',
        entryType: LedgerEntryType.payment,
        amount: 4000,
        isCharge: false,
        title: 'Payment Received (CASH)',
        createdAt: now.subtract(const Duration(days: 2)),
        paymentMode: PaymentMode.cash,
      ),
      LedgerEntry(
        id: 'sal_1',
        partyType: PartyType.labor,
        partyId: 'lab_ramesh',
        entryType: LedgerEntryType.salary,
        amount: 16000,
        isCharge: true,
        title: 'Salary — Dec 2026',
        createdAt: now.subtract(const Duration(days: 24)),
      ),
      LedgerEntry(
        id: 'lpay_1',
        partyType: PartyType.labor,
        partyId: 'lab_ramesh',
        entryType: LedgerEntryType.advance,
        amount: 6000,
        isCharge: false,
        title: 'Advance Paid (CASH)',
        createdAt: now.subtract(const Duration(days: 10)),
        paymentMode: PaymentMode.cash,
      ),
      LedgerEntry(
        id: 'sal_2',
        partyType: PartyType.labor,
        partyId: 'lab_suresh',
        entryType: LedgerEntryType.salary,
        amount: 14500,
        isCharge: true,
        title: 'Salary — Dec 2026',
        createdAt: now.subtract(const Duration(days: 24)),
      ),
      LedgerEntry(
        id: 'lpay_2',
        partyType: PartyType.labor,
        partyId: 'lab_suresh',
        entryType: LedgerEntryType.payment,
        amount: 5000,
        isCharge: false,
        title: 'Salary Paid (UPI)',
        createdAt: now.subtract(const Duration(days: 8)),
        paymentMode: PaymentMode.upi,
      ),
    ]);
  }
}
