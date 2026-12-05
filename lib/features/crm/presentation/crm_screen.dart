import 'package:flutter/material.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import 'lead_list_screen.dart';
import 'pipeline_board_screen.dart';
import 'quotation_form_screen.dart';

class CrmScreen extends StatelessWidget {
  final String initialTab;

  const CrmScreen({super.key, this.initialTab = 'pipeline'});

  int _initialIndex() {
    switch (initialTab) {
      case 'leads':
        return 1;
      case 'quotations':
        return 2;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 3,
      initialIndex: _initialIndex(),
      child: Scaffold(
        backgroundColor: AppColors.contentBackground,
        body: SafeArea(
          child: Column(
            children: [
              Material(
                color: Colors.white,
                child: TabBar(
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textSecondary,
                  tabs: [
                    Tab(
                      icon: const Icon(Icons.view_kanban_outlined, size: 18),
                      text: l10n.pipeline,
                    ),
                    Tab(
                      icon: const Icon(Icons.people_outline, size: 18),
                      text: l10n.leads,
                    ),
                    Tab(
                      icon: const Icon(Icons.request_quote_outlined, size: 18),
                      text: l10n.quotations,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              const Expanded(
                child: TabBarView(
                  children: [
                    PipelineBoardScreen(),
                    LeadListScreen(),
                    QuotationFormScreen(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
