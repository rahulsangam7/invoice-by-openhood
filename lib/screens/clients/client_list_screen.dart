import 'dart:io';

import 'package:flutter/material.dart';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import '../../main.dart';
import 'client_detail_screen.dart';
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

const Color _orange500 = Color(0xFFF97316);
const Color _green600 = Color(0xFF16A34A);

class ClientListScreen extends StatefulWidget {
  const ClientListScreen({super.key});

  @override
  State<ClientListScreen> createState() => _ClientListScreenState();
}

class _ClientListScreenState extends State<ClientListScreen> {
  bool _sortByReceivable = false;

  // ─── Currency symbol helper ─────────────────────────────────────────────

  String _currencySymbol(AppState appState) {
    final biz = appState.activeBusiness;
    return CURRENCIES[biz.currency]?.symbol ?? '\$';
  }

  String _formatAmount(double amount, String symbol) {
    return '$symbol${amount.toStringAsFixed(2)}';
  }

  // ─── CSV Import ─────────────────────────────────────────────────────────

  Future<void> _importCsv(BuildContext context) async {
    final appState = Provider.of<AppState>(context, listen: false);

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.single.path == null) return;

      final file = File(result.files.single.path!);
      final text = await file.readAsString();
      final imported = parseClientsCsv(text, appState.activeBusinessId);

      if (imported.isEmpty) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No valid clients found in CSV')),
        );
        return;
      }

      appState.importClients(imported);

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported ${imported.length} client(s)'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    }
  }

  // ─── CSV Export ─────────────────────────────────────────────────────────

  Future<void> _exportCsv(BuildContext context) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final clients = appState.activeClients;

    if (clients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No clients to export')),
      );
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln(CSV_HEADER);
    for (final c in clients) {
      buffer.writeln(clientToCsvRow(c));
    }

    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/clients_export.csv');
      await file.writeAsString(buffer.toString());

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Clients Export',
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  // ─── CSV Template Download ──────────────────────────────────────────────

  Future<void> _downloadTemplate(BuildContext context) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/clients_template.csv');
      await file.writeAsString('$CSV_HEADER\n');

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Clients CSV Template',
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    }
  }

  // ─── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final accent = Theme.of(context).primaryColor;
    final symbol = _currencySymbol(appState);

    List<Client> clients = List.of(appState.activeClients);
    if (_sortByReceivable) {
      clients.sort((a, b) {
        final ra = appState.clientReceivable(a.id);
        final rb = appState.clientReceivable(b.id);
        return rb.compareTo(ra); // highest first
      });
    }

    return Scaffold(
      backgroundColor: _slate50,
      appBar: PageHeader(
        title: 'Clients',
        actions: [
          const BusinessSwitcherChip(),
          const SizedBox(width: 8),
          // Sort toggle
          IconButton(
            icon: Icon(
              _sortByReceivable ? Icons.sort : Icons.sort_outlined,
              color: _sortByReceivable ? accent : _slate500,
              size: 22,
            ),
            tooltip: _sortByReceivable
                ? 'Default order'
                : 'Sort by receivable',
            onPressed: () {
              setState(() {
                _sortByReceivable = !_sortByReceivable;
              });
            },
          ),
          // More actions menu
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: _slate600, size: 22),
            onSelected: (value) {
              switch (value) {
                case 'template':
                  _downloadTemplate(context);
                  break;
                case 'import':
                  _importCsv(context);
                  break;
                case 'export':
                  _exportCsv(context);
                  break;
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'template',
                child: Row(
                  children: [
                    const Icon(Icons.file_download_outlined,
                        size: 18, color: _slate600),
                    const SizedBox(width: 10),
                    Text('Download CSV Template',
                        style: TextStyle(fontFamily: 'Inter',fontSize: 14)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    const Icon(Icons.upload_file_outlined,
                        size: 18, color: _slate600),
                    const SizedBox(width: 10),
                    Text('Import CSV',
                        style: TextStyle(fontFamily: 'Inter',fontSize: 14)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    const Icon(Icons.ios_share_outlined,
                        size: 18, color: _slate600),
                    const SizedBox(width: 10),
                    Text('Export CSV',
                        style: TextStyle(fontFamily: 'Inter',fontSize: 14)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: clients.isEmpty
          ? _buildEmptyState(accent)
          : _buildClientList(clients, appState, accent, symbol),
    );
  }

  // ─── Empty State ────────────────────────────────────────────────────────

  Widget _buildEmptyState(Color accent) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _slate100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.people_outline, size: 40, color: _slate400),
            ),
            const SizedBox(height: 20),
            Text(
              'No Clients Yet',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _slate800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first client to start creating invoices.',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                color: _slate400,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ClientFormScreen(isNew: true),
                ));
              },
              icon: const Icon(Icons.person_add, size: 18),
              label: Text('Add Client',
                  style: TextStyle(fontFamily: 'Inter',
                      fontSize: 14, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Client List ────────────────────────────────────────────────────────

  Widget _buildClientList(
    List<Client> clients,
    AppState appState,
    Color accent,
    String symbol,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // ── Header with count ──
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            '${clients.length} client${clients.length == 1 ? '' : 's'}',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _slate500,
            ),
          ),
        ),

        // ── Client cards ──
        ...clients.map((client) {
          final receivable = appState.clientReceivable(client.id);
          return _ClientCard(
            client: client,
            receivable: receivable,
            currencySymbol: symbol,
            accent: accent,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClientDetailScreen(clientId: client.id),
                ),
              );
            },
          );
        }),
      ],
    );
  }
}

// ─── Client Card ──────────────────────────────────────────────────────────────

class _ClientCard extends StatelessWidget {
  final Client client;
  final double receivable;
  final String currencySymbol;
  final Color accent;
  final VoidCallback onTap;

  const _ClientCard({
    required this.client,
    required this.receivable,
    required this.currencySymbol,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initial = client.companyName.isNotEmpty
        ? client.companyName[0].toUpperCase()
        : '?';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: AppCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // ── Avatar ──
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent,
                      accent.withOpacity(0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // ── Name + Contact ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      client.companyName,
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _slate900,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (client.contactPerson.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        client.contactPerson,
                        style: TextStyle(fontFamily: 'Inter',
                          fontSize: 13,
                          color: _slate500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // ── Receivable ──
              receivable > 0
                  ? Text(
                      '$currencySymbol${receivable.toStringAsFixed(2)}',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _orange500,
                      ),
                    )
                  : Text(
                      'No dues',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _green600,
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
