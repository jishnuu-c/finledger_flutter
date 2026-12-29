import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../models/crm_models.dart';

final crmServiceProvider = Provider<CrmService>((ref) {
  return CrmService(dioClient: ref.read(dioClientProvider));
});

class CrmService {
  final DioClient dioClient;

  CrmService({required this.dioClient});

  // =========================================================================
  // PIPELINE BOARD & OPPORTUNITIES
  // =========================================================================

  /// GET /api/v1/opportunities/board
  Future<OpportunityBoardData> getBoardData({
    String? search,
    int? stageId,
    String? owner,
  }) async {
    final resp = await dioClient.dio.get(Endpoints.opportunityBoard);
    final board = OpportunityBoardData.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
    if ((search != null && search.trim().isNotEmpty) ||
        stageId != null ||
        (owner != null && owner.isNotEmpty && owner != 'ALL')) {
      return board.filtered(search: search, stageId: stageId, owner: owner);
    }
    return board;
  }

  /// GET /api/v1/crm/stages
  Future<List<CrmPipelineStage>> getStages() async {
    final resp = await dioClient.dio.get(Endpoints.crmStages);
    final list = resp.data is List ? resp.data as List : const [];
    final parsed = list
        .whereType<Map>()
        .map((e) => CrmPipelineStage.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    parsed.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return parsed;
  }

  /// GET /api/v1/opportunities
  Future<CrmPage<Opportunity>> getOpportunities({
    int? stageId,
    int? customerId,
    int? ownerUserId,
    String? q,
    int page = 0,
    int size = 20,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.opportunities,
      queryParameters: {
        'page': page,
        'size': size,
        'stageId': ?stageId,
        'customerId': ?customerId,
        'ownerUserId': ?ownerUserId,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      },
    );
    return CrmPage.fromDynamic(
      resp.data,
      Opportunity.fromJson,
      defaultPageSize: size,
    );
  }

  /// GET /api/v1/opportunities/{id}
  Future<Opportunity> getOpportunityById(int id) async {
    final resp = await dioClient.dio.get('${Endpoints.opportunities}/$id');
    return Opportunity.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/opportunities
  Future<Opportunity> createOpportunity(OpportunityRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.opportunities,
      data: request.toJson(),
    );
    return Opportunity.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// PUT /api/v1/opportunities/{id}
  Future<Opportunity> updateOpportunity(
    int id,
    OpportunityRequest request,
  ) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.opportunities}/$id',
      data: request.toJson(),
    );
    return Opportunity.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// PATCH /api/v1/opportunities/{id}/stage
  Future<Opportunity> updateOpportunityStage({
    required int opportunityId,
    required int stageId,
    String? lostReason,
  }) async {
    final resp = await dioClient.dio.patch(
      '${Endpoints.opportunities}/$opportunityId/stage',
      data: {
        'stageId': stageId,
        if (lostReason != null && lostReason.trim().isNotEmpty)
          'lostReason': lostReason.trim(),
      },
    );
    return Opportunity.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// Composite detail loader matching Angular OpportunityDetailComponent
  Future<OpportunityDetail> getOpportunityDetail(int opportunityId) async {
    final opp = await getOpportunityById(opportunityId);
    final results = await Future.wait<dynamic>([
      getStages().catchError((_) => <CrmPipelineStage>[]),
      getActivities(relatedType: 'OPPORTUNITY', relatedId: opportunityId)
          .catchError((_) => <CrmActivityItem>[]),
      getQuotations(opportunityId: opportunityId, page: 0, size: 50)
          .then((p) => p.content)
          .catchError((_) => <CrmQuotation>[]),
      if (opp.customerId != null || opp.leadId != null)
        getContacts(customerId: opp.customerId, leadId: opp.leadId)
            .catchError((_) => <CrmContact>[])
      else
        Future.value(<CrmContact>[]),
    ]);

    final stages = results[0] as List<CrmPipelineStage>;
    final activities = List<CrmActivityItem>.from(
      results[1] as List<CrmActivityItem>,
    )..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final quotations = results[2] as List<CrmQuotation>;
    final contacts = results[3] as List<CrmContact>;

    final openTasks = activities
        .where((a) => a.activityType == 'TASK' && !a.isCompleted)
        .map(CrmTaskItem.fromActivity)
        .toList();

    CrmContact? primaryContact;
    if (contacts.isNotEmpty) {
      primaryContact = contacts.firstWhere(
        (c) => c.id == opp.contactId || c.isPrimary,
        orElse: () => contacts.first,
      );
    }

    return OpportunityDetail(
      opportunity: opp,
      contact: primaryContact,
      quotations: quotations,
      activities: activities,
      openTasks: openTasks,
      stages: stages,
    );
  }

  // =========================================================================
  // LEADS
  // =========================================================================

  /// GET /api/v1/leads
  Future<CrmPage<Lead>> getLeads({
    String? status,
    String? source,
    int? ownerUserId,
    String? q,
    int page = 0,
    int size = 20,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.leads,
      queryParameters: {
        'page': page,
        'size': size,
        if (status != null && status.isNotEmpty) 'status': status,
        if (source != null && source.isNotEmpty) 'source': source,
        'ownerUserId': ?ownerUserId,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      },
    );
    return CrmPage.fromDynamic(
      resp.data,
      Lead.fromJson,
      defaultPageSize: size,
    );
  }

  /// GET /api/v1/leads/{id}
  Future<Lead> getLeadById(int id) async {
    final resp = await dioClient.dio.get('${Endpoints.leads}/$id');
    return Lead.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/leads
  Future<Lead> createLead(LeadRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.leads,
      data: request.toJson(),
    );
    return Lead.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// PUT /api/v1/leads/{id}
  Future<Lead> updateLead(int id, LeadRequest request) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.leads}/$id',
      data: request.toJson(),
    );
    return Lead.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/leads/{id}/qualify
  Future<Opportunity> qualifyLead(int id) async {
    final resp = await dioClient.dio.post('${Endpoints.leads}/$id/qualify');
    return Opportunity.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/leads/{id}/convert
  Future<LeadConvertResponse> convertLead(
    int id, [
    LeadConvertRequest? request,
  ]) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.leads}/$id/convert',
      data: request?.toJson() ?? const <String, dynamic>{},
    );
    return LeadConvertResponse.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// POST /api/v1/leads/import
  Future<LeadImportResult> importLeadsFromCsv({
    required String filename,
    required List<int> bytes,
  }) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final resp = await dioClient.dio.post(
      '${Endpoints.leads}/import',
      data: formData,
    );
    return LeadImportResult.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  // =========================================================================
  // CONTACTS & ACTIVITIES
  // =========================================================================

  /// GET /api/v1/contacts
  Future<List<CrmContact>> getContacts({
    int? customerId,
    int? leadId,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.contacts,
      queryParameters: {
        'customerId': ?customerId,
        'leadId': ?leadId,
      },
    );
    return CrmPage.fromDynamic(resp.data, CrmContact.fromJson).content;
  }

  /// GET /api/v1/activities
  Future<List<CrmActivityItem>> getActivities({
    String? relatedType,
    int? relatedId,
    int? assignedUserId,
    bool? openOnly,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.activities,
      queryParameters: {
        if (relatedType != null && relatedType.isNotEmpty)
          'relatedType': relatedType,
        'relatedId': ?relatedId,
        'assignedUserId': ?assignedUserId,
        'openOnly': ?openOnly,
      },
    );
    final rawList = resp.data is List ? resp.data as List : const [];
    final parsed = rawList
        .whereType<Map>()
        .map((e) => CrmActivityItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    parsed.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return parsed;
  }

  /// POST /api/v1/activities
  Future<CrmActivityItem> createActivity(CrmActivityRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.activities,
      data: request.toJson(),
    );
    return CrmActivityItem.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// PATCH /api/v1/activities/{id}/complete
  Future<CrmActivityItem> completeActivity(int id) async {
    final resp = await dioClient.dio.patch('${Endpoints.activities}/$id/complete');
    return CrmActivityItem.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// DELETE /api/v1/activities/{id}
  Future<void> deleteActivity(int id) async {
    await dioClient.dio.delete('${Endpoints.activities}/$id');
  }

  // =========================================================================
  // QUOTATIONS
  // =========================================================================

  /// GET /api/v1/quotations
  Future<CrmPage<CrmQuotation>> getQuotations({
    int? customerId,
    int? opportunityId,
    String? status,
    String? fromDate,
    String? toDate,
    String? search,
    int page = 0,
    int size = 20,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.quotations,
      queryParameters: {
        'page': page,
        'size': size,
        'customerId': ?customerId,
        'opportunityId': ?opportunityId,
        if (status != null && status.isNotEmpty) 'status': status,
        if (fromDate != null && fromDate.isNotEmpty) 'fromDate': fromDate,
        if (toDate != null && toDate.isNotEmpty) 'toDate': toDate,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    return CrmPage.fromDynamic(
      resp.data,
      CrmQuotation.fromJson,
      defaultPageSize: size,
    );
  }

  /// GET /api/v1/quotations/{id}
  Future<CrmQuotation> getQuotationById(int id) async {
    final resp = await dioClient.dio.get('${Endpoints.quotations}/$id');
    return CrmQuotation.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/quotations
  Future<CrmQuotation> createQuotation(QuotationRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.quotations,
      data: request.toJson(),
    );
    return CrmQuotation.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// PUT /api/v1/quotations/{id}
  Future<CrmQuotation> updateQuotation(
    int id,
    QuotationRequest request,
  ) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.quotations}/$id',
      data: request.toJson(),
    );
    return CrmQuotation.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/quotations/{id}/send
  Future<CrmQuotation> sendQuotation(int id) async {
    final resp = await dioClient.dio.post('${Endpoints.quotations}/$id/send');
    return CrmQuotation.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/quotations/{id}/accept
  Future<CrmQuotation> acceptQuotation(int id) async {
    final resp = await dioClient.dio.post('${Endpoints.quotations}/$id/accept');
    return CrmQuotation.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/quotations/{id}/reject
  Future<CrmQuotation> rejectQuotation(int id) async {
    final resp = await dioClient.dio.post('${Endpoints.quotations}/$id/reject');
    return CrmQuotation.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// POST /api/v1/quotations/{id}/convert-to-invoice
  Future<ConvertToInvoiceResponse> convertQuotationToInvoice(
    int id, {
    String? invoiceDate,
    String? dueDate,
    String? notes,
  }) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.quotations}/$id/convert-to-invoice',
      data: const {},
      queryParameters: {
        if (invoiceDate != null && invoiceDate.isNotEmpty)
          'invoiceDate': invoiceDate,
        if (dueDate != null && dueDate.isNotEmpty) 'dueDate': dueDate,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return ConvertToInvoiceResponse.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/quotations/{id}/pdf
  Future<Uint8List> downloadQuotationPdf(int id) async {
    final resp = await dioClient.dio.get<List<int>>(
      '${Endpoints.quotations}/$id/pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(resp.data ?? const <int>[]);
  }
}
