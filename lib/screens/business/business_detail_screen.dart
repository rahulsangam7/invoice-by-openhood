import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'dart:convert';

import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import 'business_form_screen.dart';

class BusinessDetailScreen extends StatelessWidget {
  final String businessId;

  const BusinessDetailScreen({super.key, required this.businessId});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final business = appState.getBusiness(businessId);

    if (business == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF334155)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Text(
            'Business not found.',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 16,
              color: const Color(0xFF64748b),
            ),
          ),
        ),
      );
    }

    final accentHex = business.accentColor.isNotEmpty
        ? business.accentColor
        : DEFAULT_ACCENT;
    final accentColor = _hexToColor(accentHex);

    return Scaffold(
      backgroundColor: const Color(0xFFf8fafc),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF334155)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Business Details',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0f172a),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF334155), size: 22),
            tooltip: 'Edit',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BusinessFormScreen(businessId: businessId),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFef4444), size: 22),
            tooltip: 'Delete',
            onPressed: () => _confirmDelete(context, appState),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          children: [
            // ── Logo + Name Card ──
            _LogoNameCard(business: business, accentColor: accentColor),
            const SizedBox(height: 14),

            // ── Address Card ──
            if (_hasAddress(business.address))
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _DetailCard(
                  title: 'Address',
                  child: Text(
                    business.address.formatted(),
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 14,
                      color: const Color(0xFF334155),
                      height: 1.6,
                    ),
                  ),
                ),
              ),

            // ── Contact Card ──
            if (_hasContact(business))
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _DetailCard(
                  title: 'Contact',
                  child: Column(
                    children: [
                      if (business.phone.isNotEmpty)
                        DetailRow(label: 'Phone', value: business.phone),
                      if (business.email.isNotEmpty)
                        DetailRow(label: 'Email', value: business.email),
                      if (business.website.isNotEmpty)
                        DetailRow(label: 'Website', value: business.website),
                      if (business.taxId.isNotEmpty)
                        DetailRow(label: 'Tax ID', value: business.taxId),
                    ],
                  ),
                ),
              ),

            // ── Invoice Defaults Card ──
            if (_hasDefaults(business))
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _DetailCard(
                  title: 'Invoice Defaults',
                  child: Column(
                    children: [
                      if (business.paymentTerms.isNotEmpty)
                        DetailRow(label: 'Payment Terms', value: business.paymentTerms),
                      if (business.notes.isNotEmpty)
                        DetailRow(label: 'Notes', value: business.notes),
                      if (business.termsConditions.isNotEmpty)
                        DetailRow(label: 'Terms & Conditions', value: business.termsConditions),
                      if (business.signatoryName.isNotEmpty)
                        DetailRow(label: 'Signatory', value: business.signatoryName),
                      if (business.signatoryDesignation.isNotEmpty)
                        DetailRow(label: 'Designation', value: business.signatoryDesignation),
                    ],
                  ),
                ),
              ),

            // ── Currency & Accent ──
            _DetailCard(
              title: 'Preferences',
              child: Column(
                children: [
                  DetailRow(
                    label: 'Currency',
                    value: _currencyLabel(business.currency),
                  ),
                  _AccentRow(hex: accentHex, color: accentColor),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: AccentButton(
            label: 'Edit Business',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BusinessFormScreen(businessId: businessId),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, AppState appState) {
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
              appState.deleteBusiness(businessId);
              Navigator.pop(context); // pop detail screen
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

  bool _hasAddress(Address address) {
    return address.line1.isNotEmpty ||
        address.line2.isNotEmpty ||
        address.city.isNotEmpty ||
        address.state.isNotEmpty ||
        address.zip.isNotEmpty ||
        address.country.isNotEmpty;
  }

  bool _hasContact(BusinessProfile b) {
    return b.phone.isNotEmpty ||
        b.email.isNotEmpty ||
        b.website.isNotEmpty ||
        b.taxId.isNotEmpty;
  }

  bool _hasDefaults(BusinessProfile b) {
    return b.paymentTerms.isNotEmpty ||
        b.notes.isNotEmpty ||
        b.termsConditions.isNotEmpty ||
        b.signatoryName.isNotEmpty ||
        b.signatoryDesignation.isNotEmpty;
  }

  String _currencyLabel(String code) {
    final info = CURRENCIES[code];
    if (info != null) {
      return '$code - ${info.name} (${info.symbol})';
    }
    return code;
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _LogoNameCard extends StatelessWidget {
  final BusinessProfile business;
  final Color accentColor;

  const _LogoNameCard({required this.business, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFe2e8f0)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildLogo(),
          const SizedBox(height: 14),
          Text(
            business.name.isNotEmpty ? business.name : 'Unnamed Business',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0f172a),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    if (business.logo.isNotEmpty) {
      try {
        final bytes = base64Decode(business.logo);
        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            bytes,
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _initialAvatar(),
          ),
        );
      } catch (_) {
        return _initialAvatar();
      }
    }
    return _initialAvatar();
  }

  Widget _initialAvatar() {
    final initial = business.name.isNotEmpty
        ? business.name[0].toUpperCase()
        : 'B';
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: accentColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(fontFamily: 'Inter',
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: accentColor,
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _DetailCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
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
        children: [
          Text(
            title,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF94a3b8),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _AccentRow extends StatelessWidget {
  final String hex;
  final Color color;

  const _AccentRow({required this.hex, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Accent Color',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 14,
              color: const Color(0xFF64748b),
            ),
          ),
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFe2e8f0)),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                hex.toUpperCase(),
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF334155),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Color _hexToColor(String hex) {
  final h = hex.replaceAll('#', '');
  if (h.length == 6) {
    return Color(int.parse('FF$h', radix: 16));
  }
  return const Color(0xFF6366f1);
}
