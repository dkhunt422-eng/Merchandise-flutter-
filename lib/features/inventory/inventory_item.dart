class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.unit,
    required this.quantityOnHand,
    required this.netWeightOnHandG,
    required this.reorderLevel,
    required this.isLowStock,
    this.categoryId,
    this.categoryName,
    this.materialType,
    this.purityPercent,
    this.grossWeightG,
    this.netWeightG,
    this.purchaseRate,
    this.saleRate,
    this.makingCharge,
    this.wastagePercent,
    this.notes,
  });

  final int id;
  final int? categoryId;
  final String? categoryName;
  final String sku;
  final String name;
  final String? materialType;
  final String? purityPercent;
  final String unit;
  final String? grossWeightG;
  final String? netWeightG;
  final String quantityOnHand;
  final String netWeightOnHandG;
  final String reorderLevel;
  final bool isLowStock;
  final String? purchaseRate;
  final String? saleRate;
  final String? makingCharge;
  final String? wastagePercent;
  final String? notes;

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    return InventoryItem(
      id: json['id'] as int,
      categoryId: category is Map<String, dynamic>
          ? category['id'] as int?
          : null,
      categoryName: category is Map<String, dynamic>
          ? category['name'] as String?
          : null,
      sku: json['sku'] as String? ?? '',
      name: json['name'] as String? ?? '',
      materialType: json['material_type'] as String?,
      purityPercent: json['purity_percent']?.toString(),
      unit: json['unit'] as String? ?? 'piece',
      grossWeightG: json['gross_weight_g']?.toString(),
      netWeightG: json['net_weight_g']?.toString(),
      quantityOnHand: json['quantity_on_hand']?.toString() ?? '0.000',
      netWeightOnHandG: json['net_weight_on_hand_g']?.toString() ?? '0.000',
      reorderLevel: json['reorder_level']?.toString() ?? '0.000',
      isLowStock: json['is_low_stock'] as bool? ?? false,
      purchaseRate: json['purchase_rate']?.toString(),
      saleRate: json['sale_rate']?.toString(),
      makingCharge: json['making_charge']?.toString(),
      wastagePercent: json['wastage_percent']?.toString(),
      notes: json['notes'] as String?,
    );
  }

  static Map<String, dynamic> toPayload({
    required int? categoryId,
    required String sku,
    required String name,
    required String materialType,
    required String purityPercent,
    required String unit,
    required String grossWeightG,
    required String netWeightG,
    required String reorderLevel,
    required String purchaseRate,
    required String saleRate,
    required String makingCharge,
    required String wastagePercent,
    required String notes,
    String? openingQuantity,
    String? openingNetWeightG,
  }) => {
    'category_id': categoryId,
    'sku': sku.trim(),
    'name': name.trim(),
    'material_type': materialType.trim().isEmpty ? null : materialType.trim(),
    'purity_percent': _nullable(purityPercent),
    'unit': unit,
    'gross_weight_g': _nullable(grossWeightG),
    'net_weight_g': _nullable(netWeightG),
    'reorder_level': _decimalOrZero(reorderLevel),
    'purchase_rate': _nullable(purchaseRate),
    'sale_rate': _nullable(saleRate),
    'making_charge': _decimalOrZero(makingCharge),
    'wastage_percent': _decimalOrZero(wastagePercent),
    'notes': notes.trim().isEmpty ? null : notes.trim(),
    if (openingQuantity != null)
      'opening_quantity': _decimalOrZero(openingQuantity),
    if (openingNetWeightG != null)
      'opening_net_weight_g': _decimalOrZero(openingNetWeightG),
  };

  static String? _nullable(String value) =>
      value.trim().isEmpty ? null : value.trim();
  static String _decimalOrZero(String value) =>
      value.trim().isEmpty ? '0' : value.trim();
}

class InventoryCategory {
  const InventoryCategory({
    required this.id,
    required this.name,
    required this.slug,
  });

  final int id;
  final String name;
  final String slug;

  factory InventoryCategory.fromJson(Map<String, dynamic> json) =>
      InventoryCategory(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        slug: json['slug'] as String? ?? '',
      );
}

class InventoryPage {
  const InventoryPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
  });

  final List<InventoryItem> items;
  final int currentPage;
  final int lastPage;
}

class InventoryMovement {
  const InventoryMovement({
    required this.id,
    required this.type,
    required this.quantityDelta,
    required this.netWeightDeltaG,
    required this.notes,
    required this.createdAt,
    this.referenceCode,
    this.userName,
  });

  final int id;
  final String type;
  final String quantityDelta;
  final String netWeightDeltaG;
  final String? referenceCode;
  final String? notes;
  final String? userName;
  final DateTime? createdAt;

  factory InventoryMovement.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return InventoryMovement(
      id: json['id'] as int,
      type: json['type'] as String? ?? '',
      quantityDelta: json['quantity_delta']?.toString() ?? '0.000',
      netWeightDeltaG: json['net_weight_delta_g']?.toString() ?? '0.000',
      referenceCode: json['reference_code'] as String?,
      notes: json['notes'] as String?,
      userName: user is Map<String, dynamic> ? user['name'] as String? : null,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }
}

class InventoryMovementPage {
  const InventoryMovementPage({
    required this.movements,
    required this.currentPage,
    required this.lastPage,
  });

  final List<InventoryMovement> movements;
  final int currentPage;
  final int lastPage;
}
