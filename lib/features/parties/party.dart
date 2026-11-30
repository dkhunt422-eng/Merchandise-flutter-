enum PartyKind { customer, supplier }

class PartyRecord {
  const PartyRecord({
    required this.id,
    required this.name,
    this.customerType,
    this.companyName,
    this.email,
    this.phone,
    this.taxId,
    this.address,
    this.city,
    this.state,
    this.postalCode,
    this.notes,
  });

  final int id;
  final String name;
  final String? customerType;
  final String? companyName;
  final String? email;
  final String? phone;
  final String? taxId;
  final String? address;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? notes;

  factory PartyRecord.fromJson(Map<String, dynamic> json) => PartyRecord(
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
    customerType: json['customer_type'] as String?,
    companyName: json['company_name'] as String?,
    email: json['email'] as String?,
    phone: json['phone'] as String?,
    taxId: json['tax_id'] as String?,
    address: json['address'] as String?,
    city: json['city'] as String?,
    state: json['state'] as String?,
    postalCode: json['postal_code'] as String?,
    notes: json['notes'] as String?,
  );
}

class PartyPage {
  const PartyPage({
    required this.records,
    required this.currentPage,
    required this.lastPage,
  });

  final List<PartyRecord> records;
  final int currentPage;
  final int lastPage;
}

class PartyAccount {
  const PartyAccount({this.billing, this.orders, this.purchases});

  final Map<String, dynamic>? billing;
  final Map<String, dynamic>? orders;
  final Map<String, dynamic>? purchases;

  factory PartyAccount.fromJson(Map<String, dynamic> json) => PartyAccount(
    billing: _jsonMap(json['billing']),
    orders: _jsonMap(json['orders']),
    purchases: _jsonMap(json['purchases']),
  );
}

class PartyHistoryPage {
  const PartyHistoryPage({
    required this.records,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<Map<String, dynamic>> records;
  final int currentPage;
  final int lastPage;
  final int total;

  factory PartyHistoryPage.fromJson(Map<String, dynamic> json) {
    final meta = _jsonMap(json['meta']) ?? const <String, dynamic>{};
    final rows = json['data'] as List<dynamic>? ?? const [];
    return PartyHistoryPage(
      records: rows.whereType<Map<String, dynamic>>().toList(growable: false),
      currentPage: meta['current_page'] as int? ?? 1,
      lastPage: meta['last_page'] as int? ?? 1,
      total: meta['total'] as int? ?? rows.length,
    );
  }
}

Map<String, dynamic>? _jsonMap(dynamic value) =>
    value is Map<String, dynamic> ? value : null;
