enum UserRole { owner, labor, customer }

enum OrderStatus { newOrder, approved, inProduction, ready, dispatched, rejected }

enum EntryStatus { pending, approved, rejected }

enum PartyType { customer, labor }

enum LedgerEntryType { bill, payment, salary, advance, adjustment }

enum PaymentMode { cash, upi, bank }

enum LaborWorkScope { cutting, assembly, both }

extension LaborWorkScopeX on LaborWorkScope {
  String get label {
    switch (this) {
      case LaborWorkScope.cutting:
        return 'Cutting';
      case LaborWorkScope.assembly:
        return 'Assembly';
      case LaborWorkScope.both:
        return 'Both';
    }
  }

  List<String> get allowedStages {
    switch (this) {
      case LaborWorkScope.cutting:
        return const ['Cutting'];
      case LaborWorkScope.assembly:
        return const ['Assembly'];
      case LaborWorkScope.both:
        return const ['Assembly', 'Cutting'];
    }
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.role,
    required this.phone,
    this.email = '',
    this.password = '',
    this.active = true,
    this.monthlySalary = 0,
    this.assignedWork = LaborWorkScope.both,
    this.profileComplete = true,
    this.authProvider = 'local',
  });

  final String id;
  final String name;
  final UserRole role;
  final String phone;
  final String email;
  /// Local/demo login password for Labor accounts (mapped to Firebase Auth in prod).
  final String password;
  final bool active;
  final double monthlySalary;
  final LaborWorkScope assignedWork;
  final bool profileComplete;
  final String authProvider; // 'google' | 'password' | 'local'

  AppUser copyWith({
    String? name,
    String? phone,
    String? email,
    String? password,
    bool? active,
    double? monthlySalary,
    LaborWorkScope? assignedWork,
    bool? profileComplete,
    String? authProvider,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      role: role,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      password: password ?? this.password,
      active: active ?? this.active,
      monthlySalary: monthlySalary ?? this.monthlySalary,
      assignedWork: assignedWork ?? this.assignedWork,
      profileComplete: profileComplete ?? this.profileComplete,
      authProvider: authProvider ?? this.authProvider,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'role': role.name,
        'phone': phone,
        'email': email,
        'password': password,
        'active': active,
        'monthlySalary': monthlySalary,
        'assignedWork': assignedWork.name,
        'profileComplete': profileComplete,
        'authProvider': authProvider,
      };

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        id: map['id'] as String,
        name: map['name'] as String,
        role: UserRole.values.byName(map['role'] as String),
        phone: (map['phone'] ?? '') as String,
        email: (map['email'] ?? '') as String,
        password: (map['password'] ?? '') as String,
        active: (map['active'] ?? true) as bool,
        monthlySalary: ((map['monthlySalary'] ?? 0) as num).toDouble(),
        assignedWork: map['assignedWork'] == null
            ? LaborWorkScope.both
            : LaborWorkScope.values.byName(map['assignedWork'] as String),
        profileComplete: (map['profileComplete'] ?? true) as bool,
        authProvider: (map['authProvider'] ?? 'local') as String,
      );
}

class VisorProduct {
  /// Standard product categories for Vishnu Enterprises.
  static const List<String> categories = [
    'Local Visor',
    'PC Visor',
    'Fitting',
    'Nut',
    'Tikli',
  ];

  /// Short explanations shown in the Owner Add/Edit Product category picker.
  static const Map<String, String> categoryDescriptions = {
    'Local Visor': 'Local visor',
    'PC Visor': 'Polycarbonate visor',
    'Fitting': 'Internal helmet foam',
    'Nut': 'Helmet nuts & bolts',
    'Tikli': 'Visor holder',
  };

  const VisorProduct({
    required this.id,
    required this.name,
    required this.sku,
    required this.category,
    required this.unit,
    required this.defaultRate,
    required this.stockQty,
    this.description = '',
    this.imageBase64 = '',
    this.colorHex = 0xFF0F172A,
    this.lowStockThreshold = 100,
  });

  final String id;
  final String name;
  final String sku;
  final String category;
  final String unit;
  final double defaultRate;
  final int stockQty;
  final String description;
  /// Compressed local image chosen from the device gallery/files (base64).
  final String imageBase64;
  final int colorHex;
  final int lowStockThreshold;

  bool get isLowStock => stockQty <= lowStockThreshold;

  bool get hasLocalImage => imageBase64.isNotEmpty;

  VisorProduct copyWith({
    String? name,
    String? category,
    String? description,
    String? imageBase64,
    double? defaultRate,
    int? stockQty,
    int? lowStockThreshold,
    int? colorHex,
  }) {
    return VisorProduct(
      id: id,
      name: name ?? this.name,
      sku: sku,
      category: category ?? this.category,
      unit: unit,
      defaultRate: defaultRate ?? this.defaultRate,
      stockQty: stockQty ?? this.stockQty,
      description: description ?? this.description,
      imageBase64: imageBase64 ?? this.imageBase64,
      colorHex: colorHex ?? this.colorHex,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'sku': sku,
        'category': category,
        'unit': unit,
        'defaultRate': defaultRate,
        'stockQty': stockQty,
        'description': description,
        'imageBase64': imageBase64,
        'colorHex': colorHex,
        'lowStockThreshold': lowStockThreshold,
      };

  factory VisorProduct.fromMap(Map<String, dynamic> map) => VisorProduct(
        id: map['id'] as String,
        name: map['name'] as String,
        sku: (map['sku'] ?? '') as String,
        category: (map['category'] ?? 'Local Visor') as String,
        unit: (map['unit'] ?? 'pcs') as String,
        defaultRate: ((map['defaultRate'] ?? 0) as num).toDouble(),
        stockQty: ((map['stockQty'] ?? 0) as num).toInt(),
        description: (map['description'] ?? '') as String,
        imageBase64: (map['imageBase64'] ?? '') as String,
        colorHex: ((map['colorHex'] ?? 0xFF0F172A) as num).toInt(),
        lowStockThreshold: ((map['lowStockThreshold'] ?? 100) as num).toInt(),
      );
}

class OrderLineItem {
  const OrderLineItem({
    required this.productId,
    required this.productName,
    required this.qty,
    required this.rate,
    this.sku = '',
  });

  final String productId;
  final String productName;
  final String sku;
  final int qty;
  final double rate;

  double get lineTotal => qty * rate;

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'productName': productName,
        'sku': sku,
        'qty': qty,
        'rate': rate,
        'lineTotal': lineTotal,
      };

  factory OrderLineItem.fromMap(Map<String, dynamic> map) => OrderLineItem(
        productId: map['productId'] as String,
        productName: map['productName'] as String,
        sku: (map['sku'] ?? '') as String,
        qty: (map['qty'] as num).toInt(),
        rate: (map['rate'] as num).toDouble(),
      );
}

class FactoryOrder {
  const FactoryOrder({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.items,
    required this.status,
    required this.createdAt,
    this.notes = '',
    this.dispatchInfo = '',
    this.linkedBillNumber = '',
  });

  final String id;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final List<OrderLineItem> items;
  final OrderStatus status;
  final DateTime createdAt;
  final String notes;
  final String dispatchInfo;
  final String linkedBillNumber;

  double get totalAmount =>
      items.fold<double>(0, (sum, item) => sum + item.lineTotal);

  int get totalPieces => items.fold<int>(0, (sum, item) => sum + item.qty);

  bool get canRequestChange =>
      status != OrderStatus.dispatched && status != OrderStatus.rejected;

  FactoryOrder copyWith({
    OrderStatus? status,
    String? dispatchInfo,
    List<OrderLineItem>? items,
    String? notes,
    String? linkedBillNumber,
  }) {
    return FactoryOrder(
      id: id,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      items: items ?? this.items,
      status: status ?? this.status,
      createdAt: createdAt,
      notes: notes ?? this.notes,
      dispatchInfo: dispatchInfo ?? this.dispatchInfo,
      linkedBillNumber: linkedBillNumber ?? this.linkedBillNumber,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'orderNumber': orderNumber,
        'customerId': customerId,
        'customerName': customerName,
        'items': items.map((e) => e.toMap()).toList(),
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'notes': notes,
        'dispatchInfo': dispatchInfo,
        'linkedBillNumber': linkedBillNumber,
      };

  factory FactoryOrder.fromMap(Map<String, dynamic> map) => FactoryOrder(
        id: map['id'] as String,
        orderNumber: map['orderNumber'] as String,
        customerId: map['customerId'] as String,
        customerName: map['customerName'] as String,
        items: (map['items'] as List<dynamic>)
            .map((e) => OrderLineItem.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        status: OrderStatus.values.byName(map['status'] as String),
        createdAt: DateTime.parse(map['createdAt'] as String),
        notes: (map['notes'] ?? '') as String,
        dispatchInfo: (map['dispatchInfo'] ?? '') as String,
        linkedBillNumber: (map['linkedBillNumber'] ?? '') as String,
      );
}

class OrderChangeRequest {
  const OrderChangeRequest({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.requestedChange,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String orderId;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final String requestedChange;
  final EntryStatus status;
  final DateTime createdAt;

  OrderChangeRequest copyWith({EntryStatus? status}) {
    return OrderChangeRequest(
      id: id,
      orderId: orderId,
      orderNumber: orderNumber,
      customerId: customerId,
      customerName: customerName,
      requestedChange: requestedChange,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'orderId': orderId,
        'orderNumber': orderNumber,
        'customerId': customerId,
        'customerName': customerName,
        'requestedChange': requestedChange,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory OrderChangeRequest.fromMap(Map<String, dynamic> map) =>
      OrderChangeRequest(
        id: map['id'] as String,
        orderId: map['orderId'] as String,
        orderNumber: map['orderNumber'] as String,
        customerId: map['customerId'] as String,
        customerName: map['customerName'] as String,
        requestedChange: map['requestedChange'] as String,
        status: EntryStatus.values.byName(map['status'] as String),
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}

/// ERPNext-inspired Sales Invoice / Bill record stored in Firestore (< 1 KB).
class InvoiceBill {
  const InvoiceBill({
    required this.id,
    required this.billNumber,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.customerEmail,
    required this.items,
    required this.createdAt,
    this.notes = '',
    this.previousBalance = 0,
    this.linkedOrderNumber = '',
  });

  final String id;
  final String billNumber;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final List<OrderLineItem> items;
  final DateTime createdAt;
  final String notes;
  final double previousBalance;
  final String linkedOrderNumber;

  double get totalAmount =>
      items.fold<double>(0, (sum, item) => sum + item.lineTotal);

  int get totalPieces => items.fold<int>(0, (sum, item) => sum + item.qty);

  double get grandTotalWithDue => totalAmount + previousBalance;

  Map<String, dynamic> toMap() => {
        'id': id,
        'billNumber': billNumber,
        'customerId': customerId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerEmail': customerEmail,
        'items': items.map((e) => e.toMap()).toList(),
        'totalAmount': totalAmount,
        'previousBalance': previousBalance,
        'notes': notes,
        'linkedOrderNumber': linkedOrderNumber,
        'createdAt': createdAt.toIso8601String(),
      };

  factory InvoiceBill.fromMap(Map<String, dynamic> map) => InvoiceBill(
        id: map['id'] as String,
        billNumber: map['billNumber'] as String,
        customerId: map['customerId'] as String,
        customerName: map['customerName'] as String,
        customerPhone: (map['customerPhone'] ?? '') as String,
        customerEmail: (map['customerEmail'] ?? '') as String,
        items: (map['items'] as List<dynamic>)
            .map((e) => OrderLineItem.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        createdAt: DateTime.parse(map['createdAt'] as String),
        notes: (map['notes'] ?? '') as String,
        previousBalance: ((map['previousBalance'] ?? 0) as num).toDouble(),
        linkedOrderNumber: (map['linkedOrderNumber'] ?? '') as String,
      );
}

/// Daily production log for salary-based workers.
/// Strictly limited to two work types: 'Assembly' and 'Cutting'.
class WorkEntry {
  const WorkEntry({
    required this.id,
    required this.laborId,
    required this.laborName,
    required this.stage,
    required this.qty,
    required this.rejectedQty,
    required this.status,
    required this.createdAt,
    this.notes = '',
  });

  static const List<String> allowedStages = ['Assembly', 'Cutting'];

  final String id;
  final String laborId;
  final String laborName;
  final String stage; // 'Assembly' | 'Cutting'
  final int qty;
  final int rejectedQty;
  final EntryStatus status;
  final DateTime createdAt;
  final String notes;

  int get netGoodQty => (qty - rejectedQty).clamp(0, qty);

  WorkEntry copyWith({
    EntryStatus? status,
    int? qty,
    int? rejectedQty,
  }) {
    return WorkEntry(
      id: id,
      laborId: laborId,
      laborName: laborName,
      stage: stage,
      qty: qty ?? this.qty,
      rejectedQty: rejectedQty ?? this.rejectedQty,
      status: status ?? this.status,
      createdAt: createdAt,
      notes: notes,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'laborId': laborId,
        'laborName': laborName,
        'stage': stage,
        'qty': qty,
        'rejectedQty': rejectedQty,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'notes': notes,
      };

  factory WorkEntry.fromMap(Map<String, dynamic> map) => WorkEntry(
        id: map['id'] as String,
        laborId: map['laborId'] as String,
        laborName: map['laborName'] as String,
        stage: map['stage'] as String,
        qty: (map['qty'] as num).toInt(),
        rejectedQty: ((map['rejectedQty'] ?? 0) as num).toInt(),
        status: EntryStatus.values.byName(map['status'] as String),
        createdAt: DateTime.parse(map['createdAt'] as String),
        notes: (map['notes'] ?? '') as String,
      );
}

/// Unified ERPNext-style General Ledger entry for BOTH customers & labor.
/// Always displays explicit `+` (added to due) and `-` (paid/received/advance).
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.partyType,
    required this.partyId,
    required this.entryType,
    required this.amount,
    required this.isCharge,
    required this.title,
    required this.createdAt,
    this.paymentMode,
    this.refId = '',
    this.notes = '',
  });

  final String id;
  final PartyType partyType;
  final String partyId;
  final LedgerEntryType entryType;
  final double amount;

  /// `+` (true): adds to balance due (Customer Bill OR Labor Monthly Salary credited).
  /// `-` (false): reduces balance due (Customer Payment received OR Labor Payout/Advance).
  final bool isCharge;
  final String title;
  final DateTime createdAt;
  final PaymentMode? paymentMode;
  final String refId;
  final String notes;

  Map<String, dynamic> toMap() => {
        'id': id,
        'partyType': partyType.name,
        'partyId': partyId,
        'entryType': entryType.name,
        'amount': amount,
        'direction': isCharge ? '+' : '-',
        'title': title,
        'paymentMode': paymentMode?.name,
        'refId': refId,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory LedgerEntry.fromMap(Map<String, dynamic> map) {
    final dir = (map['direction'] ?? '+') as String;
    return LedgerEntry(
      id: map['id'] as String,
      partyType: PartyType.values.byName(map['partyType'] as String),
      partyId: map['partyId'] as String,
      entryType: LedgerEntryType.values.byName(map['entryType'] as String),
      amount: (map['amount'] as num).toDouble(),
      isCharge: dir == '+' || dir == 'debit',
      title: map['title'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      paymentMode: map['paymentMode'] == null
          ? null
          : PaymentMode.values.byName(map['paymentMode'] as String),
      refId: (map['refId'] ?? '') as String,
      notes: (map['notes'] ?? '') as String,
    );
  }
}

class LedgerRowWithBalance {
  const LedgerRowWithBalance({
    required this.entry,
    required this.runningBalance,
  });

  final LedgerEntry entry;
  final double runningBalance;
}

class LedgerSummary {
  const LedgerSummary({
    required this.totalCharged,
    required this.totalPaid,
  });

  final double totalCharged;
  final double totalPaid;

  double get balanceDue => totalCharged - totalPaid;
}
