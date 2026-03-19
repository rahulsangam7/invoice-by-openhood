import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';

// ─── Color Constants ─────────────────────────────────────────────────────────

const Color _slate50 = Color(0xFFF8FAFC);
const Color _slate200 = Color(0xFFE2E8F0);
const Color _slate500 = Color(0xFF64748B);
const Color _slate600 = Color(0xFF475569);
const Color _slate900 = Color(0xFF0F172A);

class ClientFormScreen extends StatefulWidget {
  final bool isNew;
  final String? clientId;

  const ClientFormScreen({
    super.key,
    required this.isNew,
    this.clientId,
  });

  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  late String _companyName;
  late String _contactPerson;
  late Address _address;
  late String _phone;
  late String _email;
  late String _taxId;
  bool _isDirty = false;

  @override
  void initState() {
    super.initState();

    if (!widget.isNew && widget.clientId != null) {
      final appState = Provider.of<AppState>(context, listen: false);
      final client = appState.getClient(widget.clientId!);
      if (client != null) {
        _companyName = client.companyName;
        _contactPerson = client.contactPerson;
        _address = client.address;
        _phone = client.phone;
        _email = client.email;
        _taxId = client.taxId;
        return;
      }
    }

    // Defaults for new client
    _companyName = '';
    _contactPerson = '';
    _address = Address.empty();
    _phone = '';
    _email = '';
    _taxId = '';
  }

  void _save() {
    if (_companyName.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Company name is required')),
      );
      return;
    }

    final appState = Provider.of<AppState>(context, listen: false);

    if (widget.isNew) {
      final newClient = Client(
        id: uid(),
        businessId: appState.activeBusinessId,
        companyName: _companyName.trim(),
        contactPerson: _contactPerson.trim(),
        address: _address,
        phone: _phone.trim(),
        email: _email.trim(),
        taxId: _taxId.trim(),
      );
      appState.addClient(newClient);
    } else if (widget.clientId != null) {
      final existing = appState.getClient(widget.clientId!);
      if (existing != null) {
        final updated = existing.copyWith(
          companyName: _companyName.trim(),
          contactPerson: _contactPerson.trim(),
          address: _address,
          phone: _phone.trim(),
          email: _email.trim(),
          taxId: _taxId.trim(),
        );
        appState.updateClient(widget.clientId!, updated);
      }
    }

    _isDirty = false;
    Navigator.pop(context);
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
            child: Text('Keep Editing', style: TextStyle(fontFamily: 'Inter', color: _slate500)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Discard',
                style: TextStyle(fontFamily: 'Inter',
                    fontWeight: FontWeight.w600, color: const Color(0xFFDC2626))),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _markDirty() {
    if (!_isDirty) setState(() => _isDirty = true);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isNew ? 'New Client' : 'Edit Client';

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
      backgroundColor: _slate50,
      appBar: PageHeader(
        title: title,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 22),
          onPressed: () async {
            if (_isDirty) {
              final shouldPop = await _onWillPop();
              if (shouldPop && context.mounted) Navigator.pop(context);
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // ── Company Name + Contact Person ──
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel(text: 'Basic Info'),
                const SizedBox(height: 14),
                AppInput(
                  label: 'Company Name',
                  value: _companyName,
                  onChanged: (v) { setState(() => _companyName = v); _markDirty(); },
                  placeholder: 'Enter company name',
                  icon: Icons.business_outlined,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 14),
                AppInput(
                  label: 'Contact Person',
                  value: _contactPerson,
                  onChanged: (v) { setState(() => _contactPerson = v); _markDirty(); },
                  placeholder: 'Enter contact person name',
                  icon: Icons.person_outline,
                  textCapitalization: TextCapitalization.words,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Address ──
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel(text: 'Address'),
                const SizedBox(height: 14),
                AddressFields(
                  address: _address,
                  onChanged: (a) { setState(() => _address = a); _markDirty(); },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Phone + Email + Tax ID ──
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionLabel(text: 'Contact Details'),
                const SizedBox(height: 14),
                AppInput(
                  label: 'Phone',
                  value: _phone,
                  onChanged: (v) { setState(() => _phone = v); _markDirty(); },
                  placeholder: 'Enter phone number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                AppInput(
                  label: 'Email',
                  value: _email,
                  onChanged: (v) { setState(() => _email = v); _markDirty(); },
                  placeholder: 'Enter email address',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 14),
                AppInput(
                  label: 'Tax ID',
                  value: _taxId,
                  onChanged: (v) { setState(() => _taxId = v); _markDirty(); },
                  placeholder: 'Enter tax ID (optional)',
                  icon: Icons.badge_outlined,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── Save Button ──
          AccentButton(
            label: 'Save Client',
            icon: Icons.check,
            onPressed: _save,
          ),
        ],
      ),
    ),
    );
  }
}
