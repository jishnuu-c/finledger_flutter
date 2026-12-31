import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../../shared/widgets/language_switcher.dart';
import '../data/models/settings_models.dart';
import '../data/services/settings_api_error.dart';
import '../data/services/settings_service.dart';
import '../data/services/settings_service_resolver.dart';
import 'fiscal_years_screen.dart';
import 'master_setup_screen.dart';
import 'role_management_screen.dart';
import 'user_management_screen.dart';

class CompanySettingsScreen extends StatefulWidget {
  final SettingsService? settingsService;
  final String initialTab;

  const CompanySettingsScreen({
    super.key,
    this.settingsService,
    this.initialTab = 'profile',
  });

  @override
  State<CompanySettingsScreen> createState() => _CompanySettingsScreenState();
}

class _CompanySettingsScreenState extends State<CompanySettingsScreen> {
  // Exact Angular palette tokens
  static const Color _titleColor = Color(0xFF0F172A);
  static const Color _subtitleColor = Color(0xFF64748B);
  static const Color _labelColor = Color(0xFF334155);
  static const Color _primaryBlue = Color(0xFF2563EB);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _inputBorder = Color(0xFFCBD5E1);
  static const Color _logoSectionBg = Color(0xFFF8FAFC);
  static const Color _btnSecondaryBg = Color(0xFFF1F5F9);
  static const Color _dangerRed = Color(0xFFDC2626);
  static const Color _dangerBorder = Color(0xFFFCA5A5);

  late SettingsService _service;
  bool _serviceInitialized = false;
  late String _activeTab;

  CompanyProfile? _profile;
  Uint8List? _logoBytes;
  Uint8List? _selectedLogoBytes;
  String? _selectedLogoFilename;
  bool _removeLogo = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  final _formKey = GlobalKey<FormState>();
  final _legalNameCtrl = TextEditingController();
  final _legalNameArCtrl = TextEditingController();
  final _trnCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _addressArCtrl = TextEditingController();
  final _crNumberCtrl = TextEditingController();
  final _streetNameCtrl = TextEditingController();
  final _buildingNumberCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _postalCodeCtrl = TextEditingController();
  final _zatcaOtpCtrl = TextEditingController();

  ZatcaStatusInfo? _zatcaStatus;
  bool _onboardingZatca = false;
  bool _renewingZatca = false;
  String? _zatcaFeedback;
  String? _zatcaError;

  String _countryCode = 'AE';
  String _baseCurrency = 'AED';
  int _fiscalYearStartMonth = 1;
  bool _allowNegativeStock = false;

  static const _countries = ['AE', 'SA', 'US', 'GB'];
  static const _currencies = ['AED', 'SAR', 'USD', 'EUR', 'GBP'];

  @override
  void initState() {
    super.initState();
    _activeTab = _normalizeTab(widget.initialTab);
    _legalNameCtrl.addListener(_onFormFieldChanged);
  }

  void _onFormFieldChanged() {
    if (mounted) setState(() {});
  }

  String _normalizeTab(String tab) {
    if (tab == 'company') return 'profile';
    return tab;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _service = resolveSettingsService(
        context,
        override: widget.settingsService,
      );
      _serviceInitialized = true;
      _loadCompany();
    }
  }

  @override
  void dispose() {
    _legalNameCtrl.removeListener(_onFormFieldChanged);
    _legalNameCtrl.dispose();
    _legalNameArCtrl.dispose();
    _trnCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _addressArCtrl.dispose();
    _crNumberCtrl.dispose();
    _streetNameCtrl.dispose();
    _buildingNumberCtrl.dispose();
    _districtCtrl.dispose();
    _cityCtrl.dispose();
    _postalCodeCtrl.dispose();
    _zatcaOtpCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCompany() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final profile = await _service.getCompanyProfile();
      Uint8List? logo;
      if ((profile.logoPath ?? '').isNotEmpty) {
        logo = await _service.getCompanyLogo().catchError((_) => null);
      }
      if (mounted) {
        _profile = profile;
        _logoBytes = logo;
        _selectedLogoBytes = null;
        _selectedLogoFilename = null;
        _removeLogo = false;
        _legalNameCtrl.text = profile.legalName;
        _legalNameArCtrl.text = profile.legalNameAr ?? '';
        _trnCtrl.text = profile.trn ?? '';
        _emailCtrl.text = profile.email ?? '';
        _phoneCtrl.text = profile.phone ?? '';
        _addressCtrl.text = profile.address ?? '';
        _addressArCtrl.text = profile.addressAr ?? '';
        _crNumberCtrl.text = profile.crNumber ?? '';
        _streetNameCtrl.text = profile.streetName ?? '';
        _buildingNumberCtrl.text = profile.buildingNumber ?? '';
        _districtCtrl.text = profile.district ?? '';
        _cityCtrl.text = profile.city ?? '';
        _postalCodeCtrl.text = profile.postalCode ?? '';
        _countryCode = _countries.contains(profile.countryCode)
            ? profile.countryCode
            : 'AE';
        _baseCurrency = _currencies.contains(profile.baseCurrency)
            ? profile.baseCurrency
            : 'AED';
        _fiscalYearStartMonth = profile.fiscalYearStartMonth.clamp(1, 12);
        _allowNegativeStock = profile.allowNegativeStock;
        setState(() => _isLoading = false);
        _loadZatcaStatus();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = extractSettingsErrorMessage(
            e,
            context.l10n.failedToLoadSettings,
          );
        });
      }
    }
  }

  Future<void> _pickLogo() async {
    final l10n = context.l10n;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg'],
    );
    if (files.isEmpty || !mounted) return;
    final file = files.first;
    final ext = (file.extension ?? '').toLowerCase();
    if (ext != 'png' && ext != 'jpg' && ext != 'jpeg') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.logoInvalidTypeMsg),
          backgroundColor: _dangerRed,
        ),
      );
      return;
    }
    final bytes = await file.xFile.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 2 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.logoTooLargeMsg),
          backgroundColor: _dangerRed,
        ),
      );
      return;
    }
    setState(() {
      _selectedLogoBytes = bytes;
      _selectedLogoFilename = file.name;
      _logoBytes = bytes;
      _removeLogo = false;
    });
  }

  void _onRemoveLogo() {
    setState(() {
      _selectedLogoBytes = null;
      _selectedLogoFilename = null;
      _logoBytes = null;
      _removeLogo = true;
    });
  }

  Future<void> _loadZatcaStatus() async {
    try {
      final status = await _service.getZatcaStatus();
      if (mounted) {
        setState(() => _zatcaStatus = status);
      }
    } catch (_) {
      // Non-fatal when ZATCA is not configured for non-SA companies
    }
  }

  Future<void> _onboardZatca() async {
    final otp = _zatcaOtpCtrl.text.trim();
    if (otp.isEmpty || _onboardingZatca) return;
    setState(() {
      _onboardingZatca = true;
      _zatcaFeedback = null;
      _zatcaError = null;
    });
    try {
      final status = await _service.onboardZatca(otp);
      if (mounted) {
        final l10n = context.l10n;
        _zatcaOtpCtrl.clear();
        setState(() {
          _zatcaStatus = status;
          _onboardingZatca = false;
          _zatcaFeedback = l10n.zatcaOnboardSuccessMsg(status.environment);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _onboardingZatca = false;
          _zatcaError = extractSettingsErrorMessage(
            e,
            context.l10n.zatcaOnboardFailedMsg,
          );
        });
      }
    }
  }

  Future<void> _renewZatcaCsid() async {
    final otp = _zatcaOtpCtrl.text.trim();
    if (otp.isEmpty || _renewingZatca) return;
    setState(() {
      _renewingZatca = true;
      _zatcaFeedback = null;
      _zatcaError = null;
    });
    try {
      final status = await _service.renewZatcaCsid(otp);
      if (mounted) {
        final l10n = context.l10n;
        _zatcaOtpCtrl.clear();
        setState(() {
          _zatcaStatus = status;
          _renewingZatca = false;
          _zatcaFeedback = l10n.zatcaRenewSuccessMsg;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _renewingZatca = false;
          _zatcaError = extractSettingsErrorMessage(
            e,
            context.l10n.zatcaRenewFailedMsg,
          );
        });
      }
    }
  }

  Future<void> _saveCompany() async {
    final l10n = context.l10n;
    if (!(_formKey.currentState?.validate() ?? false) || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      final updated = await _service.updateCompanyProfile(
        CompanyUpdateRequest(
          legalName: _legalNameCtrl.text.trim(),
          legalNameAr: _legalNameArCtrl.text.trim(),
          trn: _trnCtrl.text.trim(),
          countryCode: _countryCode,
          baseCurrency: _baseCurrency,
          fiscalYearStartMonth: _fiscalYearStartMonth,
          email: _emailCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          addressAr: _addressArCtrl.text.trim(),
          allowNegativeStock: _allowNegativeStock,
          isActive: _profile?.isActive ?? true,
          removeLogo: _removeLogo,
          crNumber: _crNumberCtrl.text.trim(),
          streetName: _streetNameCtrl.text.trim(),
          buildingNumber: _buildingNumberCtrl.text.trim(),
          district: _districtCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          postalCode: _postalCodeCtrl.text.trim(),
        ),
        logoBytes: _selectedLogoBytes,
        logoFilename: _selectedLogoFilename,
      );
      if (mounted) {
        setState(() {
          _profile = updated;
          _isSaving = false;
          if (_removeLogo) {
            _logoBytes = null;
          }
          _selectedLogoBytes = null;
          _selectedLogoFilename = null;
          _removeLogo = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.companyProfileSavedMsg),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              extractSettingsErrorMessage(e, l10n.failedToLoadSettings),
            ),
            backgroundColor: _dangerRed,
          ),
        );
      }
    }
  }

  String _countryName(BuildContext context, String code) {
    final l = context.l10n;
    switch (code) {
      case 'AE':
        return l.countryAE;
      case 'SA':
        return l.countrySA;
      case 'US':
        return l.countryUS;
      case 'GB':
        return l.countryGB;
      default:
        return code;
    }
  }

  String _currencyName(BuildContext context, String code) {
    final l = context.l10n;
    switch (code) {
      case 'AED':
        return l.currencyAED;
      case 'SAR':
        return l.currencySAR;
      case 'USD':
        return l.currencyUSD;
      case 'EUR':
        return l.currencyEUR;
      case 'GBP':
        return l.currencyGBP;
      default:
        return code;
    }
  }

  String _monthName(BuildContext context, int month) {
    final l = context.l10n;
    switch (month) {
      case 1:
        return l.month1;
      case 2:
        return l.month2;
      case 3:
        return l.month3;
      case 4:
        return l.month4;
      case 5:
        return l.month5;
      case 6:
        return l.month6;
      case 7:
        return l.month7;
      case 8:
        return l.month8;
      case 9:
        return l.month9;
      case 10:
        return l.month10;
      case 11:
        return l.month11;
      case 12:
        return l.month12;
      default:
        return '$month';
    }
  }

  List<({String id, String label, IconData icon})> _tabs(BuildContext ctx) {
    final l10n = ctx.l10n;
    return [
      (id: 'profile', label: l10n.companyProfile, icon: Icons.business_outlined),
      (id: 'language', label: l10n.languageAndRegion, icon: Icons.translate),
      (
        id: 'fiscal_years',
        label: l10n.fiscalYears,
        icon: Icons.calendar_month_outlined,
      ),
      (id: 'tax_rates', label: l10n.taxRates, icon: Icons.percent_outlined),
      (
        id: 'currencies',
        label: l10n.currencies,
        icon: Icons.monetization_on_outlined,
      ),
      (id: 'number_series', label: l10n.numberSeries, icon: Icons.pin_outlined),
      (
        id: 'users_roles',
        label: l10n.usersAndRoles,
        icon: Icons.people_outline,
      ),
      (id: 'roles', label: l10n.rolesTitle, icon: Icons.verified_user_outlined),
      (id: 'audit_log', label: l10n.auditLog, icon: Icons.history_outlined),
    ];
  }

  Widget _buildProfileForm(BuildContext context, {bool includeHeader = true}) {
    final l10n = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 640;

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryBlue),
      );
    }
    if (_errorMessage != null && _profile == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _subtitleColor),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadCompany,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.retryLabel),
              ),
            ],
          ),
        ),
      );
    }

    final canSubmit = !_isSaving && _legalNameCtrl.text.trim().isNotEmpty;

    final logoSection = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _logoSectionBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _inputBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: _logoBytes != null
                ? Image.memory(_logoBytes!, fit: BoxFit.contain)
                : Center(
                    child: Text(
                      l10n.noLogoLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.companyLogo,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.logoHintMsg,
                  style: const TextStyle(
                    fontSize: 12.8,
                    color: _subtitleColor,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _pickLogo,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _btnSecondaryBg,
                        foregroundColor: _labelColor,
                        side: const BorderSide(color: _inputBorder),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 34),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: Text(
                        _logoBytes != null
                            ? l10n.changeLogoBtn
                            : l10n.uploadLogoBtn,
                      ),
                    ),
                    if (_logoBytes != null)
                      OutlinedButton(
                        onPressed: _onRemoveLogo,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: _dangerRed,
                          side: const BorderSide(color: _dangerBorder),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 34),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: Text(l10n.removeLogoBtn),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final legalNameField = _FormField(
      label: '${l10n.companyLegalName} *',
      child: TextFormField(
        controller: _legalNameCtrl,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? l10n.validationRequired : null,
      ),
    );

    final legalNameArField = _FormField(
      label: l10n.legalNameArLabel,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: TextFormField(
          controller: _legalNameArCtrl,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontSize: 14.5, color: _titleColor),
          decoration: _angularDecoration(hintText: l10n.legalNameArHint),
        ),
      ),
    );

    final trnField = _FormField(
      label: l10n.trnVatLabel,
      child: TextFormField(
        controller: _trnCtrl,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(hintText: '100xxxxxxxxxxxx'),
      ),
    );

    final countryField = _FormField(
      label: '${l10n.countryCodeLabel} *',
      child: DropdownButtonFormField<String>(
        key: ValueKey('company_country_$_countryCode'),
        initialValue: _countryCode,
        isExpanded: true,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(),
        items: _countries
            .map(
              (c) => DropdownMenuItem(
                value: c,
                child: Text(
                  _countryName(context, c),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => _countryCode = v);
        },
      ),
    );

    final currencyField = _FormField(
      label: '${l10n.baseAccountingCurrencyLabel} *',
      child: DropdownButtonFormField<String>(
        key: ValueKey('company_curr_$_baseCurrency'),
        initialValue: _baseCurrency,
        isExpanded: true,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(),
        items: _currencies
            .map(
              (c) => DropdownMenuItem(
                value: c,
                child: Text(
                  _currencyName(context, c),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => _baseCurrency = v);
        },
      ),
    );

    final fiscalMonthField = _FormField(
      label: '${l10n.fiscalYearStartMonthLabel} *',
      child: DropdownButtonFormField<int>(
        key: ValueKey('company_month_$_fiscalYearStartMonth'),
        initialValue: _fiscalYearStartMonth,
        isExpanded: true,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(),
        items: List.generate(12, (i) => i + 1)
            .map(
              (m) => DropdownMenuItem(
                value: m,
                child: Text(
                  _monthName(context, m),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => _fiscalYearStartMonth = v);
        },
      ),
    );

    final emailField = _FormField(
      label: l10n.corporateEmailLabel,
      child: TextFormField(
        controller: _emailCtrl,
        keyboardType: TextInputType.emailAddress,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(),
      ),
    );

    final phoneField = _FormField(
      label: l10n.phoneNumberLabel,
      child: TextFormField(
        controller: _phoneCtrl,
        keyboardType: TextInputType.phone,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(),
      ),
    );

    final addressField = _FormField(
      label: l10n.registeredOfficeAddressLabel,
      child: TextFormField(
        controller: _addressCtrl,
        maxLines: 2,
        style: const TextStyle(fontSize: 14.5, color: _titleColor),
        decoration: _angularDecoration(),
      ),
    );

    final addressArField = _FormField(
      label: l10n.registeredAddressArLabel,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: TextFormField(
          controller: _addressArCtrl,
          textDirection: TextDirection.rtl,
          maxLines: 2,
          style: const TextStyle(fontSize: 14.5, color: _titleColor),
          decoration: _angularDecoration(
            hintText: l10n.registeredAddressArHint,
          ),
        ),
      ),
    );

    final negativeStockCheckbox = InkWell(
      onTap: () => setState(() => _allowNegativeStock = !_allowNegativeStock),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: _allowNegativeStock,
                activeColor: _primaryBlue,
                onChanged: (v) =>
                    setState(() => _allowNegativeStock = v ?? false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.allowNegativeStockDesc,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: _labelColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final saveButton = HasPermission.any(
      permissions: const ['COMPANY_EDIT', 'SETTINGS_EDIT'],
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: SizedBox(
          width: isMobile ? double.infinity : null,
          child: ElevatedButton(
            onPressed: canSubmit ? _saveCompany : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              disabledBackgroundColor: _primaryBlue.withValues(alpha: 0.6),
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(
              _isSaving
                  ? l10n.savingCompanyProfileBtn
                  : l10n.saveCompanyProfileBtn,
            ),
          ),
        ),
      ),
    );

    return Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 940),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            children: [
              if (includeHeader) ...[
                Text(
                  l10n.companyIdentityTitle,
                  style: TextStyle(
                    fontSize: isMobile ? 21 : 23.5,
                    fontWeight: FontWeight.w700,
                    color: _titleColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.companyIdentitySubtitle,
                  style: const TextStyle(fontSize: 14, color: _subtitleColor),
                ),
                const SizedBox(height: 22),
              ],
              Container(
                padding: EdgeInsets.all(isMobile ? 16 : 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    logoSection,
                    const SizedBox(height: 20),
                    if (isMobile) ...[
                      legalNameField,
                      const SizedBox(height: 14),
                      legalNameArField,
                      const SizedBox(height: 14),
                      trnField,
                      const SizedBox(height: 14),
                      countryField,
                      const SizedBox(height: 14),
                      currencyField,
                      const SizedBox(height: 14),
                      fiscalMonthField,
                      const SizedBox(height: 14),
                      emailField,
                      const SizedBox(height: 14),
                      phoneField,
                    ] else ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: legalNameField),
                          const SizedBox(width: 20),
                          Expanded(child: legalNameArField),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: trnField),
                          const SizedBox(width: 20),
                          Expanded(child: countryField),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: currencyField),
                          const SizedBox(width: 20),
                          Expanded(child: fiscalMonthField),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: emailField),
                          const SizedBox(width: 20),
                          Expanded(child: phoneField),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    addressField,
                    const SizedBox(height: 18),
                    addressArField,
                    const SizedBox(height: 20),
                    Text(
                      l10n.saudiNationalAddressTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _titleColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (isMobile) ...[
                      _saudiField(l10n.crNumberLabel, _crNumberCtrl, '1010xxxxxx'),
                      const SizedBox(height: 12),
                      _saudiField(l10n.streetNameLabel, _streetNameCtrl, 'King Fahd Rd'),
                      const SizedBox(height: 12),
                      _saudiField(l10n.buildingNumberLabel, _buildingNumberCtrl, '1234'),
                      const SizedBox(height: 12),
                      _saudiField(l10n.districtLabel, _districtCtrl, 'Olaya'),
                      const SizedBox(height: 12),
                      _saudiField(l10n.cityLabel, _cityCtrl, 'Riyadh'),
                      const SizedBox(height: 12),
                      _saudiField(l10n.postalCodeLabel, _postalCodeCtrl, '12345'),
                    ] else ...[
                      Row(
                        children: [
                          Expanded(child: _saudiField(l10n.crNumberLabel, _crNumberCtrl, '1010xxxxxx')),
                          const SizedBox(width: 16),
                          Expanded(child: _saudiField(l10n.streetNameLabel, _streetNameCtrl, 'King Fahd Rd')),
                          const SizedBox(width: 16),
                          Expanded(child: _saudiField(l10n.buildingNumberLabel, _buildingNumberCtrl, '1234')),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: _saudiField(l10n.districtLabel, _districtCtrl, 'Olaya')),
                          const SizedBox(width: 16),
                          Expanded(child: _saudiField(l10n.cityLabel, _cityCtrl, 'Riyadh')),
                          const SizedBox(width: 16),
                          Expanded(child: _saudiField(l10n.postalCodeLabel, _postalCodeCtrl, '12345')),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    negativeStockCheckbox,
                    const SizedBox(height: 20),
                    saveButton,
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildZatcaPhase2Card(context, isMobile),
            ],
          ),
        ),
      ),
    );
  }

  Widget _saudiField(
    String label,
    TextEditingController controller,
    String hint,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _labelColor,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          decoration: _angularDecoration(hintText: hint),
        ),
      ],
    );
  }

  Widget _buildZatcaPhase2Card(BuildContext context, bool isMobile) {
    final l10n = context.l10n;
    final zs = _zatcaStatus;
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.zatcaPhase2Title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _titleColor,
                ),
              ),
              if (zs != null)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _zatcaPill(
                      '${l10n.zatcaEnvironmentLabel}: ${zs.environment}',
                      const Color(0xFFEFF6FF),
                      const Color(0xFF1D4ED8),
                    ),
                    _zatcaPill(
                      zs.productionOnboarded
                          ? l10n.zatcaProductionBadge
                          : l10n.zatcaComplianceBadge,
                      zs.productionOnboarded
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFEF3C7),
                      zs.productionOnboarded
                          ? const Color(0xFF059669)
                          : const Color(0xFFD97706),
                    ),
                  ],
                ),
            ],
          ),
          if (zs != null) ...[
            const SizedBox(height: 10),
            Text(
              '${l10n.icvCounterLabel}: ${zs.icvCounter}'
              '${zs.csidExpiresAt != null && zs.csidExpiresAt!.isNotEmpty ? '  •  CSID: ${zs.csidExpiresAt}' : ''}',
              style: const TextStyle(fontSize: 12.5, color: _subtitleColor),
            ),
          ],
          const SizedBox(height: 14),
          HasPermission(
            permission: 'SETTINGS_EDIT',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.zatcaPortalOtpLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _labelColor,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _zatcaOtpCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: _angularDecoration(hintText: '123456'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed:
                          (_onboardingZatca || _zatcaOtpCtrl.text.trim().isEmpty)
                              ? null
                              : _onboardZatca,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryBlue,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        _onboardingZatca ? '...' : l10n.onboardWithZatcaLabel,
                      ),
                    ),
                    if (zs?.productionOnboarded == true)
                      OutlinedButton(
                        onPressed:
                            (_renewingZatca || _zatcaOtpCtrl.text.trim().isEmpty)
                                ? null
                                : _renewZatcaCsid,
                        child: Text(
                          _renewingZatca
                              ? '...'
                              : l10n.renewProductionCsidLabel,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_zatcaFeedback != null) ...[
            const SizedBox(height: 10),
            Text(
              _zatcaFeedback!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF059669),
              ),
            ),
          ],
          if (_zatcaError != null) ...[
            const SizedBox(height: 10),
            Text(
              _zatcaError!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _dangerRed,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _zatcaPill(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  InputDecoration _angularDecoration({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _primaryBlue),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _dangerRed),
      ),
    );
  }

  Widget _buildActiveTabBody(BuildContext context) {
    switch (_activeTab) {
      case 'language':
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: LanguageSwitcher.settingsCard(),
        );
      case 'fiscal_years':
        return FiscalYearsScreen(
          settingsService: widget.settingsService,
          embedded: true,
        );
      case 'tax_rates':
        return MasterSetupScreen(
          settingsService: widget.settingsService,
          initialTabIndex: 1,
          embedded: true,
        );
      case 'currencies':
        return MasterSetupScreen(
          settingsService: widget.settingsService,
          initialTabIndex: 2,
          embedded: true,
        );
      case 'number_series':
        return MasterSetupScreen(
          settingsService: widget.settingsService,
          initialTabIndex: 6,
          embedded: true,
        );
      case 'audit_log':
        return MasterSetupScreen(
          settingsService: widget.settingsService,
          initialTabIndex: 7,
          embedded: true,
        );
      case 'users_roles':
        return UserManagementScreen(
          settingsService: widget.settingsService,
          embedded: true,
        );
      case 'roles':
        return RoleManagementScreen(
          settingsService: widget.settingsService,
          embedded: true,
        );
      case 'profile':
      default:
        return _buildProfileForm(
          context,
          includeHeader: widget.initialTab == 'profile',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isStandaloneProfile =
        widget.initialTab == 'profile' && _activeTab == 'profile';

    if (isStandaloneProfile) {
      return Scaffold(
        backgroundColor: AppColors.contentBackground,
        body: SafeArea(
          child: _buildProfileForm(context, includeHeader: true),
        ),
      );
    }

    final tabs = _tabs(context);
    final canPop = GoRouter.maybeOf(context)?.canPop() ??
        Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 12, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (canPop)
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () {
                            final r = GoRouter.maybeOf(context);
                            if (r != null && r.canPop()) {
                              r.pop();
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.companyCurrentTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.companyCurrentSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: tabs
                          .map(
                            (t) => Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: ChoiceChip(
                                avatar: Icon(t.icon, size: 16),
                                label: Text(t.label),
                                selected: _activeTab == t.id,
                                onSelected: (_) =>
                                    setState(() => _activeTab = t.id),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(child: _buildActiveTabBody(context)),
          ],
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final Widget child;

  const _FormField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
