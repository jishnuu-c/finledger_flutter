class DeliveryNoteLine {
  final int? id;
  final int lineNo;
  final int? quotationLineId;
  final int? itemId;
  final String? itemSku;
  final String? itemUnit;
  final String description;
  final double quantity;
  final double? unitCost;
  final int? warehouseId;
  final double? quotedQuantity;

  const DeliveryNoteLine({
    this.id,
    this.lineNo = 1,
    this.quotationLineId,
    this.itemId,
    this.itemSku,
    this.itemUnit,
    required this.description,
    required this.quantity,
    this.unitCost,
    this.warehouseId,
    this.quotedQuantity,
  });

  factory DeliveryNoteLine.fromJson(Map<String, dynamic> json) {
    return DeliveryNoteLine(
      id: (json['id'] as num?)?.toInt(),
      lineNo: (json['lineNo'] as num?)?.toInt() ?? 1,
      quotationLineId: (json['quotationLineId'] as num?)?.toInt(),
      itemId: (json['itemId'] as num?)?.toInt(),
      itemSku: json['itemSku']?.toString(),
      itemUnit: json['itemUnit']?.toString(),
      description: json['description']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
      unitCost: (json['unitCost'] as num?)?.toDouble(),
      warehouseId: (json['warehouseId'] as num?)?.toInt(),
      quotedQuantity: (json['quotedQuantity'] as num?)?.toDouble(),
    );
  }
}

class DeliveryNote {
  final int id;
  final int companyId;
  final String deliveryNo;
  final int? quotationId;
  final String? quotationNo;
  final int customerId;
  final String? customerName;
  final String? customerCode;
  final int? warehouseId;
  final String? warehouseName;
  final String deliveryDate;
  final String status; // 'DRAFT' | 'DISPATCHED' | 'INVOICED' | 'VOID'
  final String? driverName;
  final String? vehicleNo;
  final String? shippingAddress;
  final String? notes;
  final int? journalEntryId;
  final int? invoiceId;
  final String? invoiceNo;
  final int? parentDeliveryNoteId;
  final String? stockStatus; // 'READY' | 'SHORTAGE' | null
  final List<DeliveryNoteLine> lines;

  const DeliveryNote({
    required this.id,
    this.companyId = 1,
    required this.deliveryNo,
    this.quotationId,
    this.quotationNo,
    required this.customerId,
    this.customerName,
    this.customerCode,
    this.warehouseId,
    this.warehouseName,
    required this.deliveryDate,
    required this.status,
    this.driverName,
    this.vehicleNo,
    this.shippingAddress,
    this.notes,
    this.journalEntryId,
    this.invoiceId,
    this.invoiceNo,
    this.parentDeliveryNoteId,
    this.stockStatus,
    this.lines = const [],
  });

  factory DeliveryNote.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'] as List? ?? const [];
    return DeliveryNote(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      deliveryNo: json['deliveryNo']?.toString() ?? '',
      quotationId: (json['quotationId'] as num?)?.toInt(),
      quotationNo: json['quotationNo']?.toString(),
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      customerName: json['customerName']?.toString(),
      customerCode: json['customerCode']?.toString(),
      warehouseId: (json['warehouseId'] as num?)?.toInt(),
      warehouseName: json['warehouseName']?.toString(),
      deliveryDate: json['deliveryDate']?.toString() ?? '',
      status: json['status']?.toString() ?? 'DRAFT',
      driverName: json['driverName']?.toString(),
      vehicleNo: json['vehicleNo']?.toString(),
      shippingAddress: json['shippingAddress']?.toString(),
      notes: json['notes']?.toString(),
      journalEntryId: (json['journalEntryId'] as num?)?.toInt(),
      invoiceId: (json['invoiceId'] as num?)?.toInt(),
      invoiceNo: json['invoiceNo']?.toString(),
      parentDeliveryNoteId: (json['parentDeliveryNoteId'] as num?)?.toInt(),
      stockStatus: json['stockStatus']?.toString(),
      lines: rawLines
          .whereType<Map>()
          .map((e) => DeliveryNoteLine.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class DeliveryNoteLineRequest {
  final int? lineNo;
  final int? quotationLineId;
  final int? itemId;
  final String description;
  final double quantity;
  final int? warehouseId;

  const DeliveryNoteLineRequest({
    this.lineNo,
    this.quotationLineId,
    this.itemId,
    required this.description,
    required this.quantity,
    this.warehouseId,
  });

  Map<String, dynamic> toJson() => {
        if (lineNo != null) 'lineNo': lineNo,
        if (quotationLineId != null) 'quotationLineId': quotationLineId,
        if (itemId != null) 'itemId': itemId,
        'description': description.trim(),
        'quantity': quantity,
        if (warehouseId != null) 'warehouseId': warehouseId,
      };
}

class DeliveryNoteRequest {
  final String deliveryDate;
  final int? warehouseId;
  final String? driverName;
  final String? vehicleNo;
  final String? shippingAddress;
  final String? notes;
  final List<DeliveryNoteLineRequest> lines;

  const DeliveryNoteRequest({
    required this.deliveryDate,
    this.warehouseId,
    this.driverName,
    this.vehicleNo,
    this.shippingAddress,
    this.notes,
    required this.lines,
  });

  Map<String, dynamic> toJson() => {
        'deliveryDate': deliveryDate,
        if (warehouseId != null) 'warehouseId': warehouseId,
        if (driverName != null && driverName!.trim().isNotEmpty)
          'driverName': driverName!.trim(),
        if (vehicleNo != null && vehicleNo!.trim().isNotEmpty)
          'vehicleNo': vehicleNo!.trim(),
        if (shippingAddress != null && shippingAddress!.trim().isNotEmpty)
          'shippingAddress': shippingAddress!.trim(),
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
        'lines': lines.map((l) => l.toJson()).toList(),
      };
}
