import 'package:flutter/material.dart';

enum TaskUrgency {
  critical,
  warning,
  normal,
}

class CrmPage<T> {
  final List<T> content;
  final int totalElements;
  final int totalPages;
  final int size;
  final int number;
  final bool first;
  final bool last;

  const CrmPage({
    required this.content,
    required this.totalElements,
    required this.totalPages,
    required this.size,
    required this.number,
    required this.first,
    required this.last,
  });

  factory CrmPage.fromDynamic(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson, {
    int defaultPageSize = 20,
  }) {
    if (data is List) {
      final items = data
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return CrmPage<T>(
        content: items,
        totalElements: items.length,
        totalPages: 1,
        size: items.isEmpty ? defaultPageSize : items.length,
        number: 0,
        first: true,
        last: true,
      );
    }
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final rawContent = map['content'];
      final items = rawContent is List
          ? rawContent
              .whereType<Map>()
              .map((e) => fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <T>[];
      final totalElements =
          (map['totalElements'] as num?)?.toInt() ?? items.length;
      final size = (map['size'] as num?)?.toInt() ?? defaultPageSize;
      final totalPages = (map['totalPages'] as num?)?.toInt() ??
          (size > 0 ? (totalElements / size).ceil() : 1);
      final number = (map['number'] as num?)?.toInt() ?? 0;
      return CrmPage<T>(
        content: items,
        totalElements: totalElements,
        totalPages: totalPages < 1 ? 1 : totalPages,
        size: size,
        number: number,
        first: map['first'] as bool? ?? number == 0,
        last: map['last'] as bool? ?? (number + 1 >= totalPages),
      );
    }
    return CrmPage<T>(
      content: const [],
      totalElements: 0,
      totalPages: 1,
      size: defaultPageSize,
      number: 0,
      first: true,
      last: true,
    );
  }
}

class CrmPipelineStage {
  final int id;
  final int? companyId;
  final String name;
  final int sortOrder;
  final int probabilityPct;
  final String stageType; // OPEN, WON, LOST

  const CrmPipelineStage({
    required this.id,
    this.companyId,
    required this.name,
    required this.sortOrder,
    required this.probabilityPct,
    required this.stageType,
  });

  bool get isWon => stageType.toUpperCase() == 'WON';
  bool get isLost => stageType.toUpperCase() == 'LOST';
  bool get isOpen => !isWon && !isLost;

  factory CrmPipelineStage.fromJson(Map<String, dynamic> json) {
    return CrmPipelineStage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      sortOrder: (json['sortOrder'] as num? ?? json['sort_order'] as num? ?? 0)
          .toInt(),
      probabilityPct: (json['probabilityPct'] as num? ??
              json['probability_pct'] as num? ??
              0)
          .toInt(),
      stageType: json['stageType'] as String? ??
          json['stage_type'] as String? ??
          'OPEN',
    );
  }
}

class Opportunity {
  final int id;
  final int? companyId;
  final String opportunityNo;
  final String title;
  final String customerName;
  final int? customerId;
  final int? contactId;
  final String? contactName;
  final int? leadId;
  final String stage;
  final int stageId;
  final double expectedValue;
  final String currencyCode;
  final int probabilityPct;
  final String expectedCloseDate;
  final String ownerName;
  final int? ownerUserId;
  final String source;
  final String? lostReason;
  final String? closedAt;
  final String? createdAt;

  const Opportunity({
    required this.id,
    this.companyId,
    required this.opportunityNo,
    required this.title,
    required this.customerName,
    this.customerId,
    this.contactId,
    this.contactName,
    this.leadId,
    required this.stage,
    required this.stageId,
    required this.expectedValue,
    this.currencyCode = 'AED',
    required this.probabilityPct,
    required this.expectedCloseDate,
    required this.ownerName,
    this.ownerUserId,
    this.source = 'WEBSITE',
    this.lostReason,
    this.closedAt,
    this.createdAt,
  });

  String get stageName => stage;
  String get ownerInitial {
    if (ownerName.trim().isEmpty) return 'U';
    return ownerName.trim()[0].toUpperCase();
  }

  Color get ownerBadgeColor {
    switch (ownerInitial) {
      case 'R':
        return const Color(0xFF2563EB);
      case 'S':
        return const Color(0xFF0D9488);
      case 'A':
        return const Color(0xFF7C3AED);
      case 'M':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF475569);
    }
  }

  Opportunity copyWith({
    int? id,
    int? companyId,
    String? opportunityNo,
    String? title,
    String? customerName,
    int? customerId,
    int? contactId,
    String? contactName,
    int? leadId,
    String? stage,
    int? stageId,
    double? expectedValue,
    String? currencyCode,
    int? probabilityPct,
    String? expectedCloseDate,
    String? ownerName,
    int? ownerUserId,
    String? source,
    String? lostReason,
    String? closedAt,
    String? createdAt,
  }) {
    return Opportunity(
      id: id ?? this.id,
      companyId: companyId ?? this.companyId,
      opportunityNo: opportunityNo ?? this.opportunityNo,
      title: title ?? this.title,
      customerName: customerName ?? this.customerName,
      customerId: customerId ?? this.customerId,
      contactId: contactId ?? this.contactId,
      contactName: contactName ?? this.contactName,
      leadId: leadId ?? this.leadId,
      stage: stage ?? this.stage,
      stageId: stageId ?? this.stageId,
      expectedValue: expectedValue ?? this.expectedValue,
      currencyCode: currencyCode ?? this.currencyCode,
      probabilityPct: probabilityPct ?? this.probabilityPct,
      expectedCloseDate: expectedCloseDate ?? this.expectedCloseDate,
      ownerName: ownerName ?? this.ownerName,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      source: source ?? this.source,
      lostReason: lostReason ?? this.lostReason,
      closedAt: closedAt ?? this.closedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'opportunityNo': opportunityNo,
      'title': title,
      'customerName': customerName,
      'customerId': customerId,
      'contactId': contactId,
      'contactName': contactName,
      'leadId': leadId,
      'stageName': stage,
      'stageId': stageId,
      'expectedValue': expectedValue,
      'currencyCode': currencyCode,
      'probabilityPct': probabilityPct,
      'expectedCloseDate': expectedCloseDate,
      'ownerUserName': ownerName,
      'ownerUserId': ownerUserId,
      'lostReason': lostReason,
      'closedAt': closedAt,
      'createdAt': createdAt,
    };
  }

  factory Opportunity.fromJson(Map<String, dynamic> json) {
    final customer = json['customerName'] as String? ??
        json['customer_name'] as String? ??
        json['contactName'] as String? ??
        'Prospect';
    final owner = json['ownerUserName'] as String? ??
        json['ownerName'] as String? ??
        json['owner_name'] as String? ??
        'Unassigned';
    return Opportunity(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt(),
      opportunityNo: json['opportunityNo'] as String? ??
          json['opportunity_no'] as String? ??
          '',
      title: json['title'] as String? ?? '',
      customerName: customer,
      customerId:
          (json['customerId'] as num? ?? json['customer_id'] as num?)?.toInt(),
      contactId:
          (json['contactId'] as num? ?? json['contact_id'] as num?)?.toInt(),
      contactName: json['contactName'] as String?,
      leadId: (json['leadId'] as num? ?? json['lead_id'] as num?)?.toInt(),
      stage: json['stageName'] as String? ??
          json['stage'] as String? ??
          'New',
      stageId:
          (json['stageId'] as num? ?? json['stage_id'] as num?)?.toInt() ?? 1,
      expectedValue: (json['expectedValue'] as num? ??
              json['expected_value'] as num? ??
              0.0)
          .toDouble(),
      currencyCode: json['currencyCode'] as String? ??
          json['currency_code'] as String? ??
          'AED',
      probabilityPct: (json['probabilityPct'] as num? ??
              json['probability_pct'] as num? ??
              0)
          .toInt(),
      expectedCloseDate: json['expectedCloseDate'] as String? ??
          json['expected_close_date'] as String? ??
          '',
      ownerName: owner,
      ownerUserId:
          (json['ownerUserId'] as num? ?? json['owner_user_id'] as num?)
              ?.toInt(),
      source: json['source'] as String? ?? 'WEBSITE',
      lostReason:
          json['lostReason'] as String? ?? json['lost_reason'] as String?,
      closedAt: json['closedAt'] as String? ?? json['closed_at'] as String?,
      createdAt:
          json['createdAt'] as String? ?? json['created_at'] as String?,
    );
  }
}

class OpportunityRequest {
  final String title;
  final int? leadId;
  final int? customerId;
  final int? contactId;
  final int stageId;
  final double? expectedValue;
  final String? currencyCode;
  final int? probabilityPct;
  final String? expectedCloseDate;
  final int? ownerUserId;
  final String? lostReason;

  const OpportunityRequest({
    required this.title,
    this.leadId,
    this.customerId,
    this.contactId,
    required this.stageId,
    this.expectedValue,
    this.currencyCode,
    this.probabilityPct,
    this.expectedCloseDate,
    this.ownerUserId,
    this.lostReason,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title.trim(),
      if (leadId != null) 'leadId': leadId,
      if (customerId != null) 'customerId': customerId,
      if (contactId != null) 'contactId': contactId,
      'stageId': stageId,
      if (expectedValue != null) 'expectedValue': expectedValue,
      if (currencyCode != null && currencyCode!.isNotEmpty)
        'currencyCode': currencyCode,
      if (probabilityPct != null) 'probabilityPct': probabilityPct,
      if (expectedCloseDate != null && expectedCloseDate!.isNotEmpty)
        'expectedCloseDate': expectedCloseDate,
      if (ownerUserId != null) 'ownerUserId': ownerUserId,
      if (lostReason != null && lostReason!.isNotEmpty)
        'lostReason': lostReason,
    };
  }
}

class OpportunityStageColumn {
  final int stageId;
  final String stageName;
  final int sortOrder;
  final int probabilityPct;
  final String stageType; // OPEN, WON, LOST
  final double totalValue;
  final int count;
  final List<Opportunity> opportunities;

  const OpportunityStageColumn({
    required this.stageId,
    required this.stageName,
    required this.sortOrder,
    required this.probabilityPct,
    required this.stageType,
    required this.totalValue,
    required this.count,
    required this.opportunities,
  });

  factory OpportunityStageColumn.fromJson(Map<String, dynamic> json) {
    final rawOpps = json['opportunities'];
    final opps = rawOpps is List
        ? rawOpps
            .whereType<Map>()
            .map((e) => Opportunity.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <Opportunity>[];
    return OpportunityStageColumn(
      stageId: (json['stageId'] as num?)?.toInt() ?? 0,
      stageName: json['stageName'] as String? ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      probabilityPct: (json['probabilityPct'] as num?)?.toInt() ?? 0,
      stageType: json['stageType'] as String? ?? 'OPEN',
      totalValue: (json['totalValue'] as num?)?.toDouble() ??
          opps.fold(0.0, (s, o) => s + o.expectedValue),
      count: (json['count'] as num?)?.toInt() ?? opps.length,
      opportunities: opps,
    );
  }
}

class BoardKpis {
  final double openPipeline;
  final double weightedForecast;
  final double wonThisQuarter;
  final double winRatePct;

  const BoardKpis({
    required this.openPipeline,
    required this.weightedForecast,
    required this.wonThisQuarter,
    required this.winRatePct,
  });

  factory BoardKpis.fromColumns(List<OpportunityStageColumn> columns) {
    var openTotal = 0.0;
    var weightedTotal = 0.0;
    var wonTotal = 0.0;
    var wonCount = 0;
    var lostCount = 0;

    for (final col in columns) {
      final type = col.stageType.toUpperCase();
      if (type == 'OPEN') {
        openTotal += col.totalValue;
        for (final opp in col.opportunities) {
          final prob = opp.probabilityPct > 0
              ? opp.probabilityPct
              : col.probabilityPct;
          weightedTotal += (opp.expectedValue * prob) / 100.0;
        }
      } else if (type == 'WON') {
        wonTotal += col.totalValue;
        wonCount += col.count;
      } else if (type == 'LOST') {
        lostCount += col.count;
      }
    }

    final totalClosed = wonCount + lostCount;
    return BoardKpis(
      openPipeline: openTotal,
      weightedForecast: (weightedTotal * 100).roundToDouble() / 100,
      wonThisQuarter: wonTotal,
      winRatePct: totalClosed > 0
          ? ((wonCount / totalClosed) * 100).roundToDouble()
          : 0.0,
    );
  }
}

class OpportunityBoardData {
  final BoardKpis kpis;
  final List<OpportunityStageColumn> columns;
  final double grandTotalValue;
  final int totalOpportunities;

  const OpportunityBoardData({
    required this.kpis,
    required this.columns,
    required this.grandTotalValue,
    required this.totalOpportunities,
  });

  List<String> get stages => columns.map((c) => c.stageName).toList();

  Map<String, List<Opportunity>> get stageOpportunities => {
        for (final col in columns) col.stageName: col.opportunities,
      };

  double totalForStage(String stage) {
    for (final col in columns) {
      if (col.stageName == stage) return col.totalValue;
    }
    return 0.0;
  }

  int countForStage(String stage) {
    for (final col in columns) {
      if (col.stageName == stage) return col.count;
    }
    return 0;
  }

  factory OpportunityBoardData.fromJson(Map<String, dynamic> json) {
    final rawCols = json['columns'];
    final cols = rawCols is List
        ? rawCols
            .whereType<Map>()
            .map((e) =>
                OpportunityStageColumn.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <OpportunityStageColumn>[];
    cols.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final totalOpps = (json['totalOpportunities'] as num?)?.toInt() ??
        cols.fold<int>(0, (s, c) => s + c.count);
    final grandTotal = (json['grandTotalValue'] as num?)?.toDouble() ??
        cols.fold<double>(0.0, (s, c) => s + c.totalValue);

    return OpportunityBoardData(
      kpis: BoardKpis.fromColumns(cols),
      columns: cols,
      grandTotalValue: grandTotal,
      totalOpportunities: totalOpps,
    );
  }

  OpportunityBoardData filtered({String? search, int? stageId, String? owner}) {
    final q = search?.trim().toLowerCase() ?? '';
    final filteredCols = columns
        .where((c) => stageId == null || c.stageId == stageId)
        .map((c) {
      final opps = c.opportunities.where((o) {
        if (owner != null && owner.isNotEmpty && owner != 'ALL') {
          if (o.ownerName != owner) return false;
        }
        if (q.isNotEmpty) {
          final match = o.title.toLowerCase().contains(q) ||
              o.customerName.toLowerCase().contains(q) ||
              o.opportunityNo.toLowerCase().contains(q);
          if (!match) return false;
        }
        return true;
      }).toList();
      final totalVal = opps.fold(0.0, (s, o) => s + o.expectedValue);
      return OpportunityStageColumn(
        stageId: c.stageId,
        stageName: c.stageName,
        sortOrder: c.sortOrder,
        probabilityPct: c.probabilityPct,
        stageType: c.stageType,
        totalValue: totalVal,
        count: opps.length,
        opportunities: opps,
      );
    }).toList();

    return OpportunityBoardData(
      kpis: BoardKpis.fromColumns(filteredCols),
      columns: filteredCols,
      grandTotalValue:
          filteredCols.fold(0.0, (s, c) => s + c.totalValue),
      totalOpportunities: filteredCols.fold(0, (s, c) => s + c.count),
    );
  }
}

class Lead {
  final int id;
  final int? companyId;
  final String leadNo;
  final String? companyName;
  final String contactName;
  final String? email;
  final String? phone;
  final String source;
  final String? industry;
  final String? city;
  final String? countryCode;
  final String status; // NEW, CONTACTED, QUALIFIED, DISQUALIFIED, CONVERTED
  final int? ownerUserId;
  final String? ownerUserName;
  final int? convertedCustomerId;
  final String? convertedCustomerName;
  final String? convertedAt;
  final String? notes;
  final String? createdAt;

  const Lead({
    required this.id,
    this.companyId,
    required this.leadNo,
    this.companyName,
    required this.contactName,
    this.email,
    this.phone,
    required this.source,
    this.industry,
    this.city,
    this.countryCode,
    required this.status,
    this.ownerUserId,
    this.ownerUserName,
    this.convertedCustomerId,
    this.convertedCustomerName,
    this.convertedAt,
    this.notes,
    this.createdAt,
  });

  bool get isConverted => status.toUpperCase() == 'CONVERTED';
  bool get isQualified => status.toUpperCase() == 'QUALIFIED';

  factory Lead.fromJson(Map<String, dynamic> json) {
    return Lead(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt(),
      leadNo: json['leadNo'] as String? ?? json['lead_no'] as String? ?? '',
      companyName:
          json['companyName'] as String? ?? json['company_name'] as String?,
      contactName: json['contactName'] as String? ??
          json['contact_name'] as String? ??
          '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      source: json['source'] as String? ?? 'WEBSITE',
      industry: json['industry'] as String?,
      city: json['city'] as String?,
      countryCode:
          json['countryCode'] as String? ?? json['country_code'] as String?,
      status: json['status'] as String? ?? 'NEW',
      ownerUserId: (json['ownerUserId'] as num?)?.toInt(),
      ownerUserName: json['ownerUserName'] as String?,
      convertedCustomerId: (json['convertedCustomerId'] as num?)?.toInt(),
      convertedCustomerName: json['convertedCustomerName'] as String?,
      convertedAt: json['convertedAt'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }
}

class LeadRequest {
  final String? companyName;
  final String contactName;
  final String? email;
  final String? phone;
  final String? source;
  final String? industry;
  final String? city;
  final String? countryCode;
  final int? ownerUserId;
  final String? notes;
  final String? status;

  const LeadRequest({
    this.companyName,
    required this.contactName,
    this.email,
    this.phone,
    this.source,
    this.industry,
    this.city,
    this.countryCode,
    this.ownerUserId,
    this.notes,
    this.status,
  });

  Map<String, dynamic> toJson() {
    return {
      if (companyName != null && companyName!.trim().isNotEmpty)
        'companyName': companyName!.trim(),
      'contactName': contactName.trim(),
      if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
      if (source != null && source!.isNotEmpty) 'source': source,
      if (industry != null && industry!.trim().isNotEmpty)
        'industry': industry!.trim(),
      if (city != null && city!.trim().isNotEmpty) 'city': city!.trim(),
      if (countryCode != null && countryCode!.trim().isNotEmpty)
        'countryCode': countryCode!.trim(),
      if (ownerUserId != null) 'ownerUserId': ownerUserId,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
      if (status != null && status!.isNotEmpty) 'status': status,
    };
  }
}

class LeadConvertRequest {
  final String? customerCode;
  final String? customerName;
  final String? trn;
  final int? arAccountId;
  final int? matchExistingCustomerId;
  final bool? forceCreate;

  const LeadConvertRequest({
    this.customerCode,
    this.customerName,
    this.trn,
    this.arAccountId,
    this.matchExistingCustomerId,
    this.forceCreate,
  });

  Map<String, dynamic> toJson() {
    return {
      if (customerCode != null && customerCode!.trim().isNotEmpty)
        'customerCode': customerCode!.trim(),
      if (customerName != null && customerName!.trim().isNotEmpty)
        'customerName': customerName!.trim(),
      if (trn != null && trn!.trim().isNotEmpty) 'trn': trn!.trim(),
      if (arAccountId != null) 'arAccountId': arAccountId,
      if (matchExistingCustomerId != null)
        'matchExistingCustomerId': matchExistingCustomerId,
      if (forceCreate != null) 'forceCreate': forceCreate,
    };
  }
}

class LeadConvertResponse {
  final int leadId;
  final String leadNo;
  final int customerId;
  final String customerCode;
  final String customerName;
  final int? contactId;
  final String? contactName;
  final String? convertedAt;
  final bool matchedExistingCustomer;

  const LeadConvertResponse({
    required this.leadId,
    required this.leadNo,
    required this.customerId,
    required this.customerCode,
    required this.customerName,
    this.contactId,
    this.contactName,
    this.convertedAt,
    required this.matchedExistingCustomer,
  });

  factory LeadConvertResponse.fromJson(Map<String, dynamic> json) {
    return LeadConvertResponse(
      leadId: (json['leadId'] as num?)?.toInt() ?? 0,
      leadNo: json['leadNo'] as String? ?? '',
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      customerCode: json['customerCode'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      contactId: (json['contactId'] as num?)?.toInt(),
      contactName: json['contactName'] as String?,
      convertedAt: json['convertedAt'] as String?,
      matchedExistingCustomer:
          (json['matchedExistingCustomer'] ?? json['matchedExisting']) as bool? ??
              false,
    );
  }
}

class LeadImportResult {
  final int totalRows;
  final int importedCount;
  final int skippedCount;
  final List<String> errors;

  const LeadImportResult({
    required this.totalRows,
    required this.importedCount,
    required this.skippedCount,
    required this.errors,
  });

  factory LeadImportResult.fromJson(Map<String, dynamic> json) {
    final rawErrors = json['errors'];
    return LeadImportResult(
      totalRows: (json['totalRows'] as num?)?.toInt() ?? 0,
      importedCount: (json['importedCount'] as num?)?.toInt() ?? 0,
      skippedCount: (json['skippedCount'] as num?)?.toInt() ?? 0,
      errors: rawErrors is List
          ? rawErrors.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class CrmContact {
  final int id;
  final int? customerId;
  final int? leadId;
  final String fullName;
  final String? jobTitle;
  final String? email;
  final String? phone;
  final String? mobile;
  final String? location;
  final bool isPrimary;

  const CrmContact({
    required this.id,
    this.customerId,
    this.leadId,
    required this.fullName,
    this.jobTitle,
    this.email,
    this.phone,
    this.mobile,
    this.location,
    this.isPrimary = true,
  });

  String get initials {
    final parts =
        fullName.trim().split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    if (parts[0].toLowerCase().startsWith('dr')) {
      if (parts.length >= 3) {
        return '${parts[1][0]}${parts[2][0]}'.toUpperCase();
      }
      return parts[1][0].toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  factory CrmContact.fromJson(Map<String, dynamic> json) {
    final firstName = json['firstName'] as String? ?? '';
    final lastName = json['lastName'] as String? ?? '';
    final combinedName = '$firstName $lastName'.trim();
    return CrmContact(
      id: (json['id'] as num?)?.toInt() ?? 0,
      customerId: (json['customerId'] as num?)?.toInt(),
      leadId: (json['leadId'] as num?)?.toInt(),
      fullName: json['fullName'] as String? ??
          json['full_name'] as String? ??
          combinedName,
      jobTitle: json['jobTitle'] as String? ?? json['job_title'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String? ?? json['mobile'] as String?,
      mobile: json['mobile'] as String?,
      location: json['location'] as String?,
      isPrimary: json['isPrimary'] as bool? ??
          json['is_primary'] as bool? ??
          true,
    );
  }
}

class QuotationLine {
  final int? id;
  final int? lineNo;
  final int? itemId;
  final String? itemSku;
  final String? itemName;
  final String description;
  final double quantity;
  final double unitPrice;
  final double discountPct;
  final int? taxRateId;
  final double taxRatePct;
  final double lineTotal;

  const QuotationLine({
    this.id,
    this.lineNo,
    this.itemId,
    this.itemSku,
    this.itemName,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.discountPct = 0.0,
    this.taxRateId,
    this.taxRatePct = 0.0,
    this.lineTotal = 0.0,
  });

  factory QuotationLine.fromJson(Map<String, dynamic> json) {
    return QuotationLine(
      id: (json['id'] as num?)?.toInt(),
      lineNo: (json['lineNo'] as num?)?.toInt(),
      itemId: (json['itemId'] as num?)?.toInt(),
      itemSku: json['itemSku'] as String?,
      itemName: json['itemName'] as String?,
      description: json['description'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1.0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      discountPct: (json['discountPct'] as num?)?.toDouble() ?? 0.0,
      taxRateId: (json['taxRateId'] as num?)?.toInt(),
      taxRatePct: (json['taxRatePct'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class QuotationLineRequest {
  final int? lineNo;
  final int? itemId;
  final String description;
  final double quantity;
  final double unitPrice;
  final double discountPct;
  final int? taxRateId;

  const QuotationLineRequest({
    this.lineNo,
    this.itemId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.discountPct = 0.0,
    this.taxRateId,
  });

  Map<String, dynamic> toJson() {
    return {
      if (lineNo != null) 'lineNo': lineNo,
      if (itemId != null) 'itemId': itemId,
      'description': description.trim(),
      'quantity': quantity,
      'unitPrice': unitPrice,
      'discountPct': discountPct,
      if (taxRateId != null) 'taxRateId': taxRateId,
    };
  }
}

class CrmQuotation {
  final int id;
  final int? companyId;
  final String quotationNo;
  final int? opportunityId;
  final String? opportunityTitle;
  final int? customerId;
  final String? customerName;
  final int? leadId;
  final String? leadNo;
  final String quoteDate;
  final String? validUntil;
  final String currencyCode;
  final double subtotal;
  final double taxTotal;
  final double total;
  final String status; // DRAFT, SENT, ACCEPTED, REJECTED, EXPIRED, INVOICED
  final int? invoiceId;
  final String? invoiceNo;
  final List<QuotationLine> lines;
  final String? createdAt;

  const CrmQuotation({
    required this.id,
    this.companyId,
    required this.quotationNo,
    this.opportunityId,
    this.opportunityTitle,
    this.customerId,
    this.customerName,
    this.leadId,
    this.leadNo,
    required this.quoteDate,
    this.validUntil,
    required this.currencyCode,
    required this.subtotal,
    required this.taxTotal,
    required this.total,
    required this.status,
    this.invoiceId,
    this.invoiceNo,
    this.lines = const [],
    this.createdAt,
  });

  factory CrmQuotation.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'];
    final parsedLines = rawLines is List
        ? rawLines
            .whereType<Map>()
            .map((e) => QuotationLine.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <QuotationLine>[];
    return CrmQuotation(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt(),
      quotationNo: json['quotationNo'] as String? ??
          json['quotation_no'] as String? ??
          '',
      opportunityId: (json['opportunityId'] as num? ??
              json['opportunity_id'] as num?)
          ?.toInt(),
      opportunityTitle: json['opportunityTitle'] as String?,
      customerId: (json['customerId'] as num?)?.toInt(),
      customerName: json['customerName'] as String?,
      leadId: (json['leadId'] as num?)?.toInt(),
      leadNo: json['leadNo'] as String?,
      quoteDate:
          json['quoteDate'] as String? ?? json['quote_date'] as String? ?? '',
      validUntil: json['validUntil'] as String?,
      currencyCode: json['currencyCode'] as String? ??
          json['currency_code'] as String? ??
          'AED',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      taxTotal: (json['taxTotal'] as num? ?? json['tax_total'] as num?)
              ?.toDouble() ??
          0.0,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'DRAFT',
      invoiceId: (json['invoiceId'] as num?)?.toInt(),
      invoiceNo: json['invoiceNo'] as String?,
      lines: parsedLines,
      createdAt: json['createdAt'] as String?,
    );
  }
}

class QuotationRequest {
  final int? opportunityId;
  final int? customerId;
  final int? leadId;
  final String quoteDate;
  final String validUntil;
  final String? currencyCode;
  final List<QuotationLineRequest> lines;

  const QuotationRequest({
    this.opportunityId,
    this.customerId,
    this.leadId,
    required this.quoteDate,
    required this.validUntil,
    this.currencyCode,
    required this.lines,
  });

  Map<String, dynamic> toJson() {
    return {
      if (opportunityId != null) 'opportunityId': opportunityId,
      if (customerId != null) 'customerId': customerId,
      if (leadId != null) 'leadId': leadId,
      'quoteDate': quoteDate,
      'validUntil': validUntil,
      if (currencyCode != null && currencyCode!.isNotEmpty)
        'currencyCode': currencyCode,
      'lines': lines.map((l) => l.toJson()).toList(),
    };
  }
}

class ConvertToInvoiceResponse {
  final int quotationId;
  final String quotationNo;
  final int invoiceId;
  final String invoiceNo;
  final String status;

  const ConvertToInvoiceResponse({
    required this.quotationId,
    required this.quotationNo,
    required this.invoiceId,
    required this.invoiceNo,
    required this.status,
  });

  factory ConvertToInvoiceResponse.fromJson(Map<String, dynamic> json) {
    return ConvertToInvoiceResponse(
      quotationId: (json['quotationId'] as num?)?.toInt() ?? 0,
      quotationNo: json['quotationNo'] as String? ?? '',
      invoiceId: (json['invoiceId'] as num?)?.toInt() ?? 0,
      invoiceNo: json['invoiceNo'] as String? ?? '',
      status: json['status'] as String? ?? 'INVOICED',
    );
  }
}

class CrmActivityItem {
  final int id;
  final String activityType; // CALL, MEETING, EMAIL, WHATSAPP, NOTE, TASK
  final String subject;
  final String? details;
  final String relatedType; // LEAD, OPPORTUNITY, CUSTOMER
  final int relatedId;
  final String authorName;
  final String createdAt;
  final String? dueAt;
  final String? completedAt;
  final int? assignedUserId;

  const CrmActivityItem({
    required this.id,
    required this.activityType,
    required this.subject,
    this.details,
    this.relatedType = 'OPPORTUNITY',
    required this.relatedId,
    required this.authorName,
    required this.createdAt,
    this.dueAt,
    this.completedAt,
    this.assignedUserId,
  });

  bool get isCompleted => completedAt != null;

  factory CrmActivityItem.fromJson(Map<String, dynamic> json) {
    return CrmActivityItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      activityType: json['activityType'] as String? ??
          json['activity_type'] as String? ??
          'NOTE',
      subject: json['subject'] as String? ?? '',
      details: json['details'] as String?,
      relatedType: json['relatedType'] as String? ??
          json['related_type'] as String? ??
          'OPPORTUNITY',
      relatedId: (json['relatedId'] as num? ?? json['related_id'] as num?)
              ?.toInt() ??
          0,
      authorName: json['assignedUserName'] as String? ??
          json['authorName'] as String? ??
          json['author_name'] as String? ??
          'CRM',
      createdAt: json['createdAt'] as String? ??
          json['created_at'] as String? ??
          '',
      dueAt: json['dueAt'] as String? ?? json['due_at'] as String?,
      completedAt: json['completedAt'] as String? ??
          json['completed_at'] as String?,
      assignedUserId: (json['assignedUserId'] as num?)?.toInt(),
    );
  }
}

class CrmActivityRequest {
  final String activityType;
  final String subject;
  final String? details;
  final String relatedType;
  final int relatedId;
  final String? dueAt;
  final int? assignedUserId;

  const CrmActivityRequest({
    required this.activityType,
    required this.subject,
    this.details,
    required this.relatedType,
    required this.relatedId,
    this.dueAt,
    this.assignedUserId,
  });

  Map<String, dynamic> toJson() {
    return {
      'activityType': activityType,
      'subject': subject.trim(),
      if (details != null && details!.trim().isNotEmpty)
        'details': details!.trim(),
      'relatedType': relatedType,
      'relatedId': relatedId,
      if (dueAt != null && dueAt!.isNotEmpty) 'dueAt': dueAt,
      if (assignedUserId != null) 'assignedUserId': assignedUserId,
    };
  }
}

class CrmTaskItem {
  final int id;
  final String title;
  final String dueDateLabel;
  final TaskUrgency urgency;
  final bool isCompleted;
  final int? activityId;

  const CrmTaskItem({
    required this.id,
    required this.title,
    required this.dueDateLabel,
    this.urgency = TaskUrgency.normal,
    this.isCompleted = false,
    this.activityId,
  });

  factory CrmTaskItem.fromActivity(CrmActivityItem act) {
    var urgency = TaskUrgency.normal;
    var dueLabel = 'No due date';
    if (act.dueAt != null && act.dueAt!.isNotEmpty) {
      final parsed = DateTime.tryParse(act.dueAt!);
      if (parsed != null) {
        final diff = parsed.difference(DateTime.now()).inDays;
        urgency = diff <= 0
            ? TaskUrgency.critical
            : diff <= 3
                ? TaskUrgency.warning
                : TaskUrgency.normal;
        dueLabel =
            '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
      } else {
        dueLabel = act.dueAt!;
      }
    }
    return CrmTaskItem(
      id: act.id,
      title: act.subject,
      dueDateLabel: dueLabel,
      urgency: urgency,
      isCompleted: act.isCompleted,
      activityId: act.id,
    );
  }
}

class StageHistoryItem {
  final String stageName;
  final String dateLabel;

  const StageHistoryItem({
    required this.stageName,
    required this.dateLabel,
  });
}

class OpportunityDetail {
  final Opportunity opportunity;
  final CrmContact? contact;
  final List<CrmQuotation> quotations;
  final List<CrmActivityItem> activities;
  final List<CrmTaskItem> openTasks;
  final List<CrmPipelineStage> stages;

  const OpportunityDetail({
    required this.opportunity,
    this.contact,
    required this.quotations,
    required this.activities,
    required this.openTasks,
    required this.stages,
  });
}
