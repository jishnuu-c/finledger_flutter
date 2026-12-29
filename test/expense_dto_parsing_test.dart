import 'package:finledger/features/expenses/data/models/expense_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Expense DTO JSON parsing parity', () {
    test('parses POSTED ExpenseDto with numeric approvedBy, attachments, approvals, and taxRateCode', () {
      final json = <String, dynamic>{
        'id': 12,
        'companyId': 1,
        'expenseNo': 'EXP-2026-0001',
        'expenseDate': '2026-12-07',
        'paidBy': 'EMPLOYEE',
        'employeeUserId': 5,
        'employeeName': 'Accountant 1',
        'currencyCode': 'SAR',
        'subtotal': 120.0,
        'taxTotal': 6.0,
        'total': 126.0,
        'status': 'POSTED',
        'submittedAt': '2026-12-07T08:00:00Z',
        'approvedBy': 1,
        'approvedByName': 'System Administrator',
        'approvedAt': '2026-12-07T09:00:00Z',
        'journalEntryNo': 'JV-2026-0042',
        'lines': [
          {
            'id': 101,
            'lineNo': 1,
            'categoryId': 3,
            'categoryName': 'Business Meals',
            'description': 'biriani',
            'amount': 120.0,
            'taxRateCode': 'VAT5',
            'taxAmount': 6.0,
            'isBillable': false,
          },
        ],
        'attachments': [
          {
            'id': 501,
            'fileName': 'receipt1.jpg',
            'contentType': 'image/jpeg',
            'sizeBytes': 12040,
            'storageKey': 'exp/12/receipt1.jpg',
            'uploadedAt': '2026-12-07T07:59:00Z',
          },
          {
            'id': 502,
            'fileName': 'receipt2.pdf',
            'contentType': 'application/pdf',
            'sizeBytes': 34000,
            'storageKey': 'exp/12/receipt2.pdf',
            'uploadedAt': '2026-12-07T07:59:30Z',
          },
        ],
        'approvals': [
          {
            'step': 1,
            'approver': 'System Administrator',
            'decision': 'APPROVED',
            'at': '2026-12-07T09:00:00Z',
            'comment': 'Approved inline',
          },
        ],
      };

      final exp = Expense.fromJson(json);
      expect(exp.id, 12);
      expect(exp.expenseNo, 'EXP-2026-0001');
      expect(exp.status, 'POSTED');
      expect(exp.approvedBy, 'System Administrator');
      expect(exp.attachmentCount, 2);
      expect(exp.paidByDisplay, 'Employee');
      expect(exp.categorySummary, 'Business Meals');
      expect(exp.lines.single.taxRateName, 'VAT5');
      expect(exp.approvals.single.approverName, 'System Administrator');
      expect(exp.approvals.single.decidedAt, '2026-12-07T09:00:00Z');
    });

    test('derives Company paidByDisplay when paidBy is COMPANY', () {
      final exp = Expense.fromJson({
        'id': 13,
        'expenseNo': 'EXP-2026-0004',
        'expenseDate': '2026-12-08',
        'paidBy': 'COMPANY',
        'status': 'APPROVED',
        'approvedBy': 2,
        'subtotal': 50.0,
        'taxTotal': 0.0,
        'total': 50.0,
      });
      expect(exp.paidByDisplay, 'Company');
      expect(exp.approvedBy, '2');
    });

    test('ExpenseKpis.fromJson defaults cleanly to zero with no mock fallbacks', () {
      final kpis = ExpenseKpis.fromJson(const {});
      expect(kpis.thisMonthPosted, 0.0);
      expect(kpis.awaitingApproval, 0.0);
      expect(kpis.awaitingClaimsCount, 0);
      expect(kpis.toReimburse, 0.0);
      expect(kpis.toReimburseClaimsCount, 0);
      expect(kpis.topCategory, 'None');
      expect(kpis.topCategoryAmount, 0.0);
    });
  });
}
