class BusinessProfile {
  const BusinessProfile({
    required this.businessName,
    this.legalName,
    this.email,
    this.phone,
    this.taxId,
    this.address,
    this.city,
    this.state,
    this.postalCode,
    this.country,
  });

  final String businessName;
  final String? legalName;
  final String? email;
  final String? phone;
  final String? taxId;
  final String? address;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? country;

  factory BusinessProfile.fromJson(Map<String, dynamic> json) =>
      BusinessProfile(
        businessName:
            json['business_name'] as String? ?? 'Raj Silver Industries',
        legalName: json['legal_name'] as String?,
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        taxId: json['tax_id'] as String?,
        address: json['address'] as String?,
        city: json['city'] as String?,
        state: json['state'] as String?,
        postalCode: json['postal_code'] as String?,
        country: json['country'] as String?,
      );

  Map<String, dynamic> toPayload() => {
    'business_name': businessName.trim(),
    'legal_name': _nullable(legalName),
    'email': _nullable(email),
    'phone': _nullable(phone),
    'tax_id': _nullable(taxId),
    'address': _nullable(address),
    'city': _nullable(city),
    'state': _nullable(state),
    'postal_code': _nullable(postalCode),
    'country': _nullable(country),
  };

  static String? _nullable(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}

class UserPreferences {
  const UserPreferences({required this.themeMode, required this.compactMode});

  final String themeMode;
  final bool compactMode;

  factory UserPreferences.fromJson(Map<String, dynamic> json) =>
      UserPreferences(
        themeMode: json['theme_mode'] as String? ?? 'system',
        compactMode: json['compact_mode'] as bool? ?? false,
      );
}
