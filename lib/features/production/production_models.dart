class ProductionMaterial {
  const ProductionMaterial({
    required this.id,
    required this.inventoryItemId,
    required this.name,
    required this.sku,
    required this.unit,
    required this.issuedQuantity,
    required this.issuedWeightG,
    required this.consumedQuantity,
    required this.consumedWeightG,
    required this.returnedQuantity,
    required this.returnedWeightG,
  });

  final int id;
  final int inventoryItemId;
  final String name;
  final String sku;
  final String unit;
  final String issuedQuantity;
  final String issuedWeightG;
  final String consumedQuantity;
  final String consumedWeightG;
  final String returnedQuantity;
  final String returnedWeightG;

  factory ProductionMaterial.fromJson(Map<String, dynamic> json) {
    final item = json['inventory_item'] as Map<String, dynamic>? ?? const {};
    return ProductionMaterial(
      id: json['id'] as int,
      inventoryItemId: json['inventory_item_id'] as int,
      name: item['name'] as String? ?? '',
      sku: item['sku'] as String? ?? '',
      unit: item['unit'] as String? ?? '',
      issuedQuantity: json['issued_quantity']?.toString() ?? '0.000',
      issuedWeightG: json['issued_net_weight_g']?.toString() ?? '0.000',
      consumedQuantity: json['consumed_quantity']?.toString() ?? '0.000',
      consumedWeightG: json['consumed_net_weight_g']?.toString() ?? '0.000',
      returnedQuantity: json['returned_quantity']?.toString() ?? '0.000',
      returnedWeightG: json['returned_net_weight_g']?.toString() ?? '0.000',
    );
  }
}

class ProductionStage {
  const ProductionStage({
    required this.id,
    required this.name,
    required this.position,
    required this.status,
  });

  final int id;
  final String name;
  final int position;
  final String status;

  factory ProductionStage.fromJson(Map<String, dynamic> json) =>
      ProductionStage(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        position: json['position'] as int? ?? 0,
        status: json['status'] as String? ?? 'pending',
      );
}

class ProductionAssignment {
  const ProductionAssignment({
    required this.employeeId,
    required this.name,
    required this.code,
    this.jobTitle,
  });

  final int employeeId;
  final String name;
  final String code;
  final String? jobTitle;

  factory ProductionAssignment.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] as Map<String, dynamic>? ?? const {};
    return ProductionAssignment(
      employeeId: employee['id'] as int,
      name: employee['name'] as String? ?? '',
      code: employee['employee_code'] as String? ?? '',
      jobTitle: employee['job_title'] as String?,
    );
  }
}

class ProductionJob {
  const ProductionJob({
    required this.id,
    required this.jobNumber,
    required this.productName,
    required this.status,
    required this.priority,
    required this.targetQuantity,
    required this.targetWeightG,
    required this.actualQuantity,
    required this.actualWeightG,
    required this.wastageWeightG,
    required this.materials,
    required this.assignments,
    required this.stages,
    this.finishedItemId,
    this.finishedItemName,
    this.dueDate,
    this.notes,
  });

  final int id;
  final String jobNumber;
  final String productName;
  final String status;
  final String priority;
  final String targetQuantity;
  final String targetWeightG;
  final String actualQuantity;
  final String actualWeightG;
  final String wastageWeightG;
  final int? finishedItemId;
  final String? finishedItemName;
  final String? dueDate;
  final String? notes;
  final List<ProductionMaterial> materials;
  final List<ProductionAssignment> assignments;
  final List<ProductionStage> stages;

  factory ProductionJob.fromJson(Map<String, dynamic> json) {
    final finished = json['finished_item'] as Map<String, dynamic>?;
    return ProductionJob(
      id: json['id'] as int,
      jobNumber: json['job_number'] as String? ?? '',
      productName: json['product_name'] as String? ?? '',
      status: json['status'] as String? ?? 'planned',
      priority: json['priority'] as String? ?? 'normal',
      targetQuantity: json['target_quantity']?.toString() ?? '0.000',
      targetWeightG: json['target_net_weight_g']?.toString() ?? '0.000',
      actualQuantity: json['actual_quantity']?.toString() ?? '0.000',
      actualWeightG: json['actual_net_weight_g']?.toString() ?? '0.000',
      wastageWeightG: json['wastage_weight_g']?.toString() ?? '0.000',
      finishedItemId: json['finished_item_id'] as int?,
      finishedItemName: finished?['name'] as String?,
      dueDate: json['due_date'] as String?,
      notes: json['notes'] as String?,
      materials: (json['materials'] as List<dynamic>? ?? const [])
          .map(
            (row) => ProductionMaterial.fromJson(row as Map<String, dynamic>),
          )
          .toList(growable: false),
      assignments: (json['assignments'] as List<dynamic>? ?? const [])
          .map(
            (row) => ProductionAssignment.fromJson(row as Map<String, dynamic>),
          )
          .toList(growable: false),
      stages: (json['stages'] as List<dynamic>? ?? const [])
          .map((row) => ProductionStage.fromJson(row as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
