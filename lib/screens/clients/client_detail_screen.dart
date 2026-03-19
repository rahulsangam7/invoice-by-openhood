import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import 'client_form_screen.dart';

// ─── Color Constants ─────────────────────────────────────────────────────────

const Color _slate50 = Color(0xFFF8FAFC);
const Color _slate100 = Color(0xFFF1F5F9);
const Color _slate200 = Color(0xFFE2E8F0);
const Color _slate400 = Color(0xFF94A3B8);
const Color _slate500 = Color(0xFF64748B);
const Color _slate600 = Color(0xFF475569);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate900 = Color(0xFF0F172A);

const Color _red600 = Color(0xFFDC2626);

class ClientDetailScreen extends StatelessWidget {
  final String clientId;

  const ClientDetailScreen({super.key, required this.clientId});

  // ─── Delete Confirmation ────────────────────────────────────────────────

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Client',
          style: TextStyle(fontFamily: 'Inter',fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Are you sure you want to delete this client? This action cannot be undone.',
          style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: _slate600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
                color: _slate500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
                color: _red600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!context.mounted) return;
      Provider.of<AppState>(context, listen: false).deleteClient(clientId);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final client = appState.getClient(clientId);
    final accent = Theme.of(context).primaryColor;

    if (client == null) {
      return Scaffold(
        backgroundColor: _slate50,
        appBar: PageHeader(
          title: 'Client',
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, size: 22),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Text(
            'Client not found',
            style: TextStyle(fontFamily: 'Inter',fontSize: 16, color: _slate500),
          ),
        ),
      );
    }

    final initial = client.companyName.isNotEmpty
        ? client.companyName[0].toUpperCase()
        : '?';

    final addressText = client.address.formatted();

    return Scaffold(
      backgroundColor: _slate50,
      appBar: PageHeader(
        title: 'Client Details',
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: _slate600,
            tooltip: 'Edit',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClientFormScreen(
                    isNew: false,
                    clientId: clientId,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            color: _red600,
            tooltip: 'Delete',
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // ── Name + Contact Card ──
          AppCard(
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent,
                        accent.withOpacity(0.7),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client.companyName,
                        style: TextStyle(fontFamily: 'Inter',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: _slate900,
                        ),
                      ),
                      if (client.contactPerson.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          client.contactPerson,
                          style: TextStyle(fontFamily: 'Inter',
                            fontSize: 14,
                            color: _slate500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ── Address Card ──
          if (addressText.isNotEmpty) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel(text: 'Address'),
                  const SizedBox(height: 10),
                  Text(
                    addressText,
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 14,
                      color: _slate800,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── Contact Info Card ──
          if (client.phone.isNotEmpty ||
              client.email.isNotEmpty ||
              client.taxId.isNotEmpty)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel(text: 'Contact Information'),
                  const SizedBox(height: 10),
                  if (client.phone.isNotEmpty)
                    DetailRow(
                      label: 'Phone',
                      value: client.phone,
                      icon: Icons.phone_outlined,
                    ),
                  if (client.email.isNotEmpty)
                    DetailRow(
                      label: 'Email',
                      value: client.email,
                      icon: Icons.email_outlined,
                    ),
                  if (client.taxId.isNotEmpty)
                    DetailRow(
                      label: 'Tax ID',
                      value: client.taxId,
                      icon: Icons.badge_outlined,
                    ),
                ],
              ),
            ),

          const SizedBox(height: 24),

          // ── Edit Button ──
          AccentButton(
            label: 'Edit Client',
            icon: Icons.edit_outlined,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClientFormScreen(
                    isNew: false,
                    clientId: clientId,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
