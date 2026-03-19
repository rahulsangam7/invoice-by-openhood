import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:image_picker/image_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'dart:convert';

import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';

class BusinessFormScreen extends StatefulWidget {
  final String? businessId;

  const BusinessFormScreen({super.key, this.businessId});

  @override
  State<BusinessFormScreen> createState() => _BusinessFormScreenState();
}

class _BusinessFormScreenState extends State<BusinessFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();

  // ── Name & Logo ──
  late TextEditingController _nameCtrl;
  String _logoBase64 = '';

  // ── Address ──
  late TextEditingController _line1Ctrl;
  late TextEditingController _line2Ctrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _stateCtrl;
  late TextEditingController _zipCtrl;
  late TextEditingController _countryCtrl;

  // ── Contact ──
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _websiteCtrl;
  late TextEditingController _taxIdCtrl;

  // ── Invoice Defaults ──
  late TextEditingController _paymentTermsCtrl;
  late TextEditingController _notesCtrl;
  late TextEditingController _termsConditionsCtrl;
  late TextEditingController _sigNameCtrl;
  late TextEditingController _sigDesignationCtrl;

  // ── Currency ──
  String _currency = 'USD';

  // ── Accent Color ──
  Color _accentColor = const Color(0xFF6366f1);
  late TextEditingController _hexCtrl;

  bool _isDirty = false;
  bool get _isEditing => widget.businessId != null;

  static const _presetSwatches = [
    Color(0xFF6366f1), // indigo
    Color(0xFF3b82f6), // blue
    Color(0xFF06b6d4), // cyan
    Color(0xFF10b981), // emerald
    Color(0xFFeab308), // yellow
    Color(0xFFf97316), // orange
    Color(0xFFef4444), // red
    Color(0xFFec4899), // pink
    Color(0xFF8b5cf6), // violet
    Color(0xFF0ea5e9), // sky
    Color(0xFF14b8a6), // teal
    Color(0xFF84cc16), // lime
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _line1Ctrl = TextEditingController();
    _line2Ctrl = TextEditingController();
    _cityCtrl = TextEditingController();
    _stateCtrl = TextEditingController();
    _zipCtrl = TextEditingController();
    _countryCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _websiteCtrl = TextEditingController();
    _taxIdCtrl = TextEditingController();
    _paymentTermsCtrl = TextEditingController();
    _notesCtrl = TextEditingController();
    _termsConditionsCtrl = TextEditingController();
    _sigNameCtrl = TextEditingController();
    _sigDesignationCtrl = TextEditingController();
    _hexCtrl = TextEditingController(text: '#6366f1');

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBusiness());
  }

  void _loadBusiness() {
    if (!_isEditing) return;
    final appState = context.read<AppState>();
    final biz = appState.getBusiness(widget.businessId!);
    if (biz == null) return;

    setState(() {
      _nameCtrl.text = biz.name;
      _logoBase64 = biz.logo;

      _line1Ctrl.text = biz.address.line1;
      _line2Ctrl.text = biz.address.line2;
      _cityCtrl.text = biz.address.city;
      _stateCtrl.text = biz.address.state;
      _zipCtrl.text = biz.address.zip;
      _countryCtrl.text = biz.address.country;

      _phoneCtrl.text = biz.phone;
      _emailCtrl.text = biz.email;
      _websiteCtrl.text = biz.website;
      _taxIdCtrl.text = biz.taxId;

      _paymentTermsCtrl.text = biz.paymentTerms;
      _notesCtrl.text = biz.notes;
      _termsConditionsCtrl.text = biz.termsConditions;
      _sigNameCtrl.text = biz.signatoryName;
      _sigDesignationCtrl.text = biz.signatoryDesignation;

      _currency = biz.currency.isNotEmpty ? biz.currency : 'USD';

      if (biz.accentColor.isNotEmpty) {
        _accentColor = _hexToColor(biz.accentColor);
        _hexCtrl.text = biz.accentColor;
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _line1Ctrl.dispose();
    _line2Ctrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _zipCtrl.dispose();
    _countryCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _websiteCtrl.dispose();
    _taxIdCtrl.dispose();
    _paymentTermsCtrl.dispose();
    _notesCtrl.dispose();
    _termsConditionsCtrl.dispose();
    _sigNameCtrl.dispose();
    _sigDesignationCtrl.dispose();
    _hexCtrl.dispose();
    super.dispose();
  }

  // ─── Logo picking ──────────────────────────────────────────────────────────

  Future<void> _pickLogo() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _logoBase64 = base64Encode(bytes);
    });
  }

  void _removeLogo() {
    setState(() {
      _logoBase64 = '';
    });
  }

  // ─── Color picking ─────────────────────────────────────────────────────────

  void _openColorPicker() {
    Color tempColor = _accentColor;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Pick Accent Color',
          style: TextStyle(fontFamily: 'Inter',fontWeight: FontWeight.w600, fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: tempColor,
            onColorChanged: (color) => tempColor = color,
            enableAlpha: false,
            hexInputBar: true,
            labelTypes: const [],
            pickerAreaHeightPercent: 0.7,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(fontFamily: 'Inter',color: const Color(0xFF64748b)),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _accentColor = tempColor;
                _hexCtrl.text = _colorToHex(tempColor);
              });
              Navigator.pop(ctx);
            },
            child: Text(
              'Select',
              style: TextStyle(fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
                color: const Color(0xFF6366f1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onHexChanged(String value) {
    final hex = value.startsWith('#') ? value : '#$value';
    if (hex.length == 7) {
      try {
        final color = _hexToColor(hex);
        setState(() {
          _accentColor = color;
        });
      } catch (_) {}
    }
  }

  // ─── Save ──────────────────────────────────────────────────────────────────

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final appState = context.read<AppState>();
    final hexStr = _colorToHex(_accentColor);

    final profile = BusinessProfile(
      id: _isEditing ? widget.businessId! : uid(),
      name: _nameCtrl.text.trim(),
      logo: _logoBase64,
      address: Address(
        line1: _line1Ctrl.text.trim(),
        line2: _line2Ctrl.text.trim(),
        city: _cityCtrl.text.trim(),
        state: _stateCtrl.text.trim(),
        zip: _zipCtrl.text.trim(),
        country: _countryCtrl.text.trim(),
      ),
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      website: _websiteCtrl.text.trim(),
      taxId: _taxIdCtrl.text.trim(),
      paymentTerms: _paymentTermsCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      termsConditions: _termsConditionsCtrl.text.trim(),
      signatoryName: _sigNameCtrl.text.trim(),
      signatoryDesignation: _sigDesignationCtrl.text.trim(),
      currency: _currency,
      accentColor: hexStr,
    );

    if (_isEditing) {
      appState.updateBusiness(widget.businessId!, profile);
    } else {
      appState.addBusiness(profile);
    }

    _isDirty = false;
    Navigator.pop(context);
  }

  // ─── Delete ────────────────────────────────────────────────────────────────

  void _confirmDelete() {
    if (!_isEditing) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Business',
          style: TextStyle(fontFamily: 'Inter',fontWeight: FontWeight.w600, fontSize: 17),
        ),
        content: Text(
          'This will permanently delete this business and all its clients and invoices. This action cannot be undone.',
          style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: const Color(0xFF475569), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748b),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx); // close dialog
              final appState = context.read<AppState>();
              appState.deleteBusiness(widget.businessId!);
              Navigator.pop(context); // pop form screen
            },
            child: Text(
              'Delete',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFFef4444),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (!_isDirty) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Discard changes?',
            style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 17)),
        content: Text('You have unsaved changes. Are you sure you want to leave?',
            style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: const Color(0xFF475569))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep Editing',
                style: TextStyle(fontFamily: 'Inter', color: const Color(0xFF64748b))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Discard',
                style: TextStyle(fontFamily: 'Inter',
                    fontWeight: FontWeight.w600, color: const Color(0xFFef4444))),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
      backgroundColor: const Color(0xFFf8fafc),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF334155)),
          onPressed: () async {
            if (_isDirty) {
              final shouldPop = await _onWillPop();
              if (shouldPop && context.mounted) Navigator.pop(context);
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _isEditing ? 'Edit Business' : 'New Business',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0f172a),
          ),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFef4444), size: 22),
              tooltip: 'Delete',
              onPressed: _confirmDelete,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Name + Logo ──
              _buildCardSection(
                children: [
                  const SectionLabel(text: 'Business Name & Logo'),
                  const SizedBox(height: 12),
                  AppInput(
                    label: 'Business Name',
                    value: _nameCtrl.text,
                    onChanged: (v) { setState(() { _nameCtrl.text = v; _isDirty = true; }); },
                    placeholder: 'e.g. Acme Corp',
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  _buildLogoSection(),
                ],
              ),
              const SizedBox(height: 14),

              // ── Address ──
              _buildCardSection(
                children: [
                  const SectionLabel(text: 'Address'),
                  const SizedBox(height: 12),
                  AddressFields(
                    address: Address(
                      line1: _line1Ctrl.text,
                      line2: _line2Ctrl.text,
                      city: _cityCtrl.text,
                      state: _stateCtrl.text,
                      zip: _zipCtrl.text,
                      country: _countryCtrl.text,
                    ),
                    onChanged: (addr) => setState(() {
                      _line1Ctrl.text = addr.line1;
                      _line2Ctrl.text = addr.line2;
                      _cityCtrl.text = addr.city;
                      _stateCtrl.text = addr.state;
                      _zipCtrl.text = addr.zip;
                      _countryCtrl.text = addr.country;
                      _isDirty = true;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Contact ──
              _buildCardSection(
                children: [
                  const SectionLabel(text: 'Contact Information'),
                  const SizedBox(height: 12),
                  AppInput(
                    label: 'Phone',
                    value: _phoneCtrl.text,
                    onChanged: (v) => setState(() { _phoneCtrl.text = v; _isDirty = true; }),
                    placeholder: '+1 (555) 000-0000',
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  AppInput(
                    label: 'Email',
                    value: _emailCtrl.text,
                    onChanged: (v) => setState(() { _emailCtrl.text = v; _isDirty = true; }),
                    placeholder: 'hello@acme.com',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  AppInput(
                    label: 'Website',
                    value: _websiteCtrl.text,
                    onChanged: (v) => setState(() { _websiteCtrl.text = v; _isDirty = true; }),
                    placeholder: 'https://acme.com',
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 12),
                  AppInput(
                    label: 'Tax ID / GST Number',
                    value: _taxIdCtrl.text,
                    onChanged: (v) => setState(() { _taxIdCtrl.text = v; _isDirty = true; }),
                    placeholder: 'e.g. 22AAAAA0000A1Z5',
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Invoice Defaults ──
              _buildCardSection(
                children: [
                  const SectionLabel(text: 'Invoice Defaults'),
                  const SizedBox(height: 12),
                  AppTextArea(
                    label: 'Payment Terms',
                    value: _paymentTermsCtrl.text,
                    onChanged: (v) => setState(() { _paymentTermsCtrl.text = v; _isDirty = true; }),
                    placeholder: 'e.g. Net 30 days',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  AppTextArea(
                    label: 'Default Notes',
                    value: _notesCtrl.text,
                    onChanged: (v) => setState(() { _notesCtrl.text = v; _isDirty = true; }),
                    placeholder: 'Notes to appear on invoices',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  AppTextArea(
                    label: 'Terms & Conditions',
                    value: _termsConditionsCtrl.text,
                    onChanged: (v) => setState(() { _termsConditionsCtrl.text = v; _isDirty = true; }),
                    placeholder: 'Standard terms and conditions',
                    maxLines: 4,
                  ),
                  const SizedBox(height: 12),
                  AppInput(
                    label: 'Signatory Name',
                    value: _sigNameCtrl.text,
                    onChanged: (v) => setState(() { _sigNameCtrl.text = v; _isDirty = true; }),
                    placeholder: 'e.g. John Doe',
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  AppInput(
                    label: 'Signatory Designation',
                    value: _sigDesignationCtrl.text,
                    onChanged: (v) => setState(() { _sigDesignationCtrl.text = v; _isDirty = true; }),
                    placeholder: 'e.g. Director',
                    textCapitalization: TextCapitalization.words,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Currency ──
              _buildCardSection(
                children: [
                  const SectionLabel(text: 'Currency'),
                  const SizedBox(height: 12),
                  _buildCurrencyDropdown(),
                ],
              ),
              const SizedBox(height: 14),

              // ── Accent Color ──
              _buildCardSection(
                children: [
                  const SectionLabel(text: 'Accent Color'),
                  const SizedBox(height: 12),
                  _buildPresetSwatches(),
                  const SizedBox(height: 14),
                  _buildHexInput(),
                  const SizedBox(height: 14),
                  _buildColorPickerButton(),
                ],
              ),
              const SizedBox(height: 24),

              // ── Save Button ──
              AccentButton(
                label: 'Save Business',
                onPressed: _save,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    ),
    );
  }

  // ─── Card wrapper ──────────────────────────────────────────────────────────

  Widget _buildCardSection({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  // ─── Logo section ──────────────────────────────────────────────────────────

  Widget _buildLogoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Logo',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            // Logo preview
            GestureDetector(
              onTap: _pickLogo,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFf1f5f9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFe2e8f0),
                    style: BorderStyle.solid,
                  ),
                ),
                child: _logoBase64.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.memory(
                          base64Decode(_logoBase64),
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.image_outlined,
                            color: Color(0xFF94a3b8),
                            size: 28,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.add_photo_alternate_outlined,
                        color: Color(0xFF94a3b8),
                        size: 28,
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: _pickLogo,
                  child: Text(
                    _logoBase64.isEmpty ? 'Upload Logo' : 'Change Logo',
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF6366f1),
                    ),
                  ),
                ),
                if (_logoBase64.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: _removeLogo,
                    child: Text(
                      'Remove',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFef4444),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }

  // ─── Currency dropdown ─────────────────────────────────────────────────────

  Widget _buildCurrencyDropdown() {
    return DropdownButtonFormField<String>(
      value: _currency,
      decoration: InputDecoration(
        labelText: 'Currency',
        labelStyle: TextStyle(fontFamily: 'Inter',
          fontSize: 14,
          color: const Color(0xFF64748b),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFe2e8f0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFe2e8f0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6366f1), width: 1.5),
        ),
        filled: true,
        fillColor: const Color(0xFFf8fafc),
      ),
      style: TextStyle(fontFamily: 'Inter',
        fontSize: 15,
        color: const Color(0xFF1e293b),
      ),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF94a3b8)),
      items: CURRENCIES.entries.map((entry) {
        return DropdownMenuItem<String>(
          value: entry.key,
          child: Text(
            '${entry.key} - ${entry.value.name} (${entry.value.symbol})',
            style: TextStyle(fontFamily: 'Inter',fontSize: 14),
          ),
        );
      }).toList(),
      onChanged: (val) {
        if (val != null) {
          setState(() => _currency = val);
        }
      },
    );
  }

  // ─── Preset color swatches ─────────────────────────────────────────────────

  Widget _buildPresetSwatches() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _presetSwatches.map((color) {
        final isSelected = _accentColor.value == color.value;
        return GestureDetector(
          onTap: () {
            setState(() {
              _accentColor = color;
              _hexCtrl.text = _colorToHex(color);
            });
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
              border: isSelected
                  ? Border.all(color: const Color(0xFF1e293b), width: 2.5)
                  : Border.all(color: Colors.transparent),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: color.withOpacity(0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: _contrastColor(color),
                  )
                : null,
          ),
        );
      }).toList(),
    );
  }

  // ─── Hex text input ────────────────────────────────────────────────────────

  Widget _buildHexInput() {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _accentColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFe2e8f0)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(
            controller: _hexCtrl,
            decoration: InputDecoration(
              labelText: 'Hex Color',
              hintText: '#6366f1',
              labelStyle: TextStyle(fontFamily: 'Inter',fontSize: 13, color: const Color(0xFF64748b)),
              hintStyle: TextStyle(fontFamily: 'Inter',fontSize: 14, color: const Color(0xFFcbd5e1)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFe2e8f0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFe2e8f0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF6366f1), width: 1.5),
              ),
              filled: true,
              fillColor: const Color(0xFFf8fafc),
            ),
            style: TextStyle(fontFamily: 'Inter',fontSize: 15, color: const Color(0xFF1e293b)),
            onChanged: _onHexChanged,
          ),
        ),
      ],
    );
  }

  // ─── Advanced color picker button ──────────────────────────────────────────

  Widget _buildColorPickerButton() {
    return GestureDetector(
      onTap: _openColorPicker,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFe2e8f0)),
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xFFf8fafc),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.palette_outlined, size: 18, color: Color(0xFF64748b)),
            const SizedBox(width: 8),
            Text(
              'Advanced Color Picker',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Utility functions ────────────────────────────────────────────────────────

Color _hexToColor(String hex) {
  final h = hex.replaceAll('#', '');
  if (h.length == 6) {
    return Color(int.parse('FF$h', radix: 16));
  }
  return const Color(0xFF6366f1);
}

String _colorToHex(Color color) {
  return '#${color.value.toRadixString(16).substring(2).padLeft(6, '0')}';
}

Color _contrastColor(Color color) {
  final luminance = (0.299 * color.red + 0.587 * color.green + 0.114 * color.blue) / 255;
  return luminance > 0.5 ? const Color(0xFF1e293b) : Colors.white;
}
