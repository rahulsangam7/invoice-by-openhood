import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import 'invoice_detail_screen.dart';
import 'invoice_preview_screen.dart';
import 'invoice_form_screen.dart';

// ─── Color constants ────────────────────────────────────────────────────────

const Color _slate50 = Color(0xFFF8FAFC);
const Color _slate100 = Color(0xFFF1F5F9);
const Color _slate200 = Color(0xFFE2E8F0);
const Color _slate400 = Color(0xFF94A3B8);
const Color _slate500 = Color(0xFF64748B);
const Color _slate600 = Color(0xFF475569);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate900 = Color(0xFF0F172A);

// ─── InvoiceListScreen ──────────────────────────────────────────────────────

class InvoiceListScreen extends StatelessWidget {
  final String docType; // 'invoice' or 'quote'

  const InvoiceListScreen({super.key, required this.docType});

  bool get _isInvoice => docType == 'invoice';
  String get _title => _isInvoice ? 'Invoices' : 'Quotes';

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final allInvoices = appState.invoices
        .where((i) =>
            i.type == (_isInvoice ? InvoiceType.invoice : InvoiceType.quote) &&
            i.businessId == appState.activeBusinessId)
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          _title,
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: _slate900,
          ),
        ),
        centerTitle: false,
        actions: [
          _CsvMenuButton(docType: docType),
        ],
      ),
      body: allInvoices.isEmpty
          ? _buildEmptyState(context)
          : _buildGroupedList(context, appState, allInvoices),
    );
  }

  // ── Empty state ──────────────────────────────────────────────────────────

  Widget _buildEmptyState(BuildContext context) {
    final accent = Theme.of(context).primaryColor;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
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
              child: Icon(
                _isInvoice
                    ? Icons.receipt_long_outlined
                    : Icons.request_quote_outlined,
                size: 40,
                color: _slate400,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _isInvoice ? 'No Invoices Yet' : 'No Quotes Yet',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _slate800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isInvoice
                  ? 'Create your first invoice to start billing clients.'
                  : 'Create your first quote to send proposals to clients.',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                color: _slate500,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => InvoiceFormScreen(docType: docType),
                ));
              },
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                _isInvoice ? 'Create Invoice' : 'Create Quote',
                style: TextStyle(fontFamily: 'Inter',
                    fontSize: 14, fontWeight: FontWeight.w600),
              ),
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

  // ── Grouped list ─────────────────────────────────────────────────────────

  Widget _buildGroupedList(
    BuildContext context,
    AppState appState,
    List<Invoice> allInvoices,
  ) {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    final groups = _isInvoice
        ? _buildInvoiceGroups(allInvoices, todayDate)
        : _buildQuoteGroups(allInvoices);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final group = groups[index];
        if (group.invoices.isEmpty) return const SizedBox.shrink();
        return _GroupSection(
          group: group,
          appState: appState,
          docType: docType,
        );
      },
    );
  }

  List<_InvoiceGroup> _buildInvoiceGroups(
    List<Invoice> invoices,
    DateTime todayDate,
  ) {
    final overdue = <Invoice>[];
    final sent = <Invoice>[];
    final draft = <Invoice>[];
    final paid = <Invoice>[];

    for (final inv in invoices) {
      if (inv.status == InvoiceStatus.sent && inv.dueDate.isNotEmpty) {
        try {
          final due = DateTime.parse(inv.dueDate);
          if (due.isBefore(todayDate)) {
            overdue.add(inv);
            continue;
          }
        } catch (_) {}
        sent.add(inv);
      } else if (inv.status == InvoiceStatus.draft) {
        draft.add(inv);
      } else if (inv.status == InvoiceStatus.paid) {
        paid.add(inv);
      } else if (inv.status == InvoiceStatus.sent) {
        sent.add(inv);
      }
    }

    return [
      _InvoiceGroup('Overdue', const Color(0xFFDC2626), overdue),
      _InvoiceGroup('Sent', const Color(0xFF2563EB), sent),
      _InvoiceGroup('Draft', _slate500, draft),
      _InvoiceGroup('Paid', const Color(0xFF059669), paid),
    ];
  }

  List<_InvoiceGroup> _buildQuoteGroups(List<Invoice> invoices) {
    final draft = <Invoice>[];
    final sent = <Invoice>[];
    final accepted = <Invoice>[];
    final declined = <Invoice>[];

    for (final inv in invoices) {
      switch (inv.status) {
        case InvoiceStatus.draft:
          draft.add(inv);
          break;
        case InvoiceStatus.sent:
          sent.add(inv);
          break;
        case InvoiceStatus.accepted:
          accepted.add(inv);
          break;
        case InvoiceStatus.declined:
          declined.add(inv);
          break;
        default:
          draft.add(inv);
      }
    }

    return [
      _InvoiceGroup('Draft', _slate500, draft),
      _InvoiceGroup('Sent', const Color(0xFF2563EB), sent),
      _InvoiceGroup('Accepted', const Color(0xFF059669), accepted),
      _InvoiceGroup('Declined', const Color(0xFFDC2626), declined),
    ];
  }
}

// ─── Data classes ──────────────────────────────────────────────────────────

class _InvoiceGroup {
  final String label;
  final Color color;
  final List<Invoice> invoices;

  _InvoiceGroup(this.label, this.color, this.invoices);
}

// ─── Group section widget ──────────────────────────────────────────────────

class _GroupSection extends StatelessWidget {
  final _InvoiceGroup group;
  final AppState appState;
  final String docType;

  const _GroupSection({
    required this.group,
    required this.appState,
    required this.docType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        // ── Group header with label + count badge
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: group.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                group.label,
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: group.color,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: group.color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '${group.invoices.length}',
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: group.color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // ── Invoice cards
        ...group.invoices.map(
          (inv) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _InvoiceCard(
              invoice: inv,
              appState: appState,
              docType: docType,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Invoice card ──────────────────────────────────────────────────────────

class _InvoiceCard extends StatelessWidget {
  final Invoice invoice;
  final AppState appState;
  final String docType;

  const _InvoiceCard({
    required this.invoice,
    required this.appState,
    required this.docType,
  });

  @override
  Widget build(BuildContext context) {
    // Resolve client name
    final client = invoice.snapshotClient;
    final liveClient = appState.getClient(invoice.clientId);
    final clientName = client?.companyName ??
        liveClient?.companyName ??
        'No Client';

    // Compute totals
    final totals = calcTotals(invoice);

    final currencyInfo = CURRENCIES[invoice.currency];
    final sym = currencyInfo?.symbol ?? '\$';
    final grandStr = '${sym}${totals.grand.toStringAsFixed(2)}';
    final balanceStr = '${sym}${totals.balance.toStringAsFixed(2)}';
    final hasPartialPayment =
        totals.balance > 0 && totals.balance < totals.grand;

    // Determine displayed status
    String displayStatus = invoice.status.label;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    if (invoice.status == InvoiceStatus.sent &&
        invoice.dueDate.isNotEmpty &&
        docType == 'invoice') {
      try {
        final due = DateTime.parse(invoice.dueDate);
        if (due.isBefore(todayDate)) displayStatus = 'Overdue';
      } catch (_) {}
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvoiceDetailScreen(
              invoiceId: invoice.id,
              docType: docType,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _slate200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Row 1: Invoice number + status pill
              Row(
                children: [
                  Expanded(
                    child: Text(
                      invoice.invoiceNumber,
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _slate800,
                      ),
                    ),
                  ),
                  StatusPill(status: displayStatus),
                ],
              ),
              const SizedBox(height: 8),
              // ── Row 2: Client name
              Text(
                clientName,
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 13,
                  color: _slate600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              // ── Row 3: Due date + grand total
              Row(
                children: [
                  if (invoice.dueDate.isNotEmpty) ...[
                    Icon(Icons.calendar_today_outlined,
                        size: 12, color: _slate400),
                    const SizedBox(width: 4),
                    Text(
                      formatDate(invoice.dueDate),
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 12,
                        color: _slate500,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        grandStr,
                        style: TextStyle(fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _slate900,
                        ),
                      ),
                      if (hasPartialPayment)
                        Text(
                          'Balance: $balanceStr',
                          style: TextStyle(fontFamily: 'Inter',
                            fontSize: 11,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // ── Action buttons row
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InvoicePreviewScreen(
                              invoiceId: invoice.id,
                              docType: docType,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.share_outlined, size: 16),
                      label: Text(
                        'Share',
                        style: TextStyle(fontFamily: 'Inter',fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _slate600,
                        side: const BorderSide(color: _slate200),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InvoiceDetailScreen(
                              invoiceId: invoice.id,
                              docType: docType,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: Text(
                        'View',
                        style: TextStyle(fontFamily: 'Inter',fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _slate600,
                        side: const BorderSide(color: _slate200),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── CSV menu button ───────────────────────────────────────────────────────

class _CsvMenuButton extends StatelessWidget {
  final String docType;

  const _CsvMenuButton({required this.docType});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: _slate600),
      onSelected: (value) => _handleCsvAction(context, value),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'template',
          child: ListTile(
            leading: Icon(Icons.download_outlined, size: 20),
            title: Text('Download CSV Template'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        const PopupMenuItem(
          value: 'import',
          child: ListTile(
            leading: Icon(Icons.upload_file_outlined, size: 20),
            title: Text('Import from CSV'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
        const PopupMenuItem(
          value: 'export',
          child: ListTile(
            leading: Icon(Icons.file_download_outlined, size: 20),
            title: Text('Export to CSV'),
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ),
      ],
    );
  }

  Future<void> _handleCsvAction(BuildContext ctx, String action) async {
    final appState = ctx.read<AppState>();

    switch (action) {
      case 'template':
        await _downloadTemplate(ctx);
        break;
      case 'import':
        await _importCsv(ctx, appState);
        break;
      case 'export':
        await _exportCsv(ctx, appState);
        break;
    }
  }

  Future<void> _downloadTemplate(BuildContext ctx) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/${docType}_template.csv');
      await file.writeAsString(INVOICE_CSV_HEADER);
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(content: Text('Template saved to ${file.path}')),
        );
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(content: Text('Failed to save template: $e')),
        );
      }
    }
  }

  Future<void> _importCsv(BuildContext ctx, AppState appState) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.isEmpty) return;

      final path = result.files.single.path;
      if (path == null) return;

      final content = await File(path).readAsString();
      final rows = const CsvToListConverter().convert(content);
      if (rows.length <= 1) {
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            const SnackBar(content: Text('CSV file is empty or has only headers.')),
          );
        }
        return;
      }

      var count = 0;
      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.isEmpty) continue;

        final inv = Invoice(
          id: uid(),
          type: docType == 'quote' ? InvoiceType.quote : InvoiceType.invoice,
          businessId: appState.activeBusinessId,
          invoiceNumber: '${row.length > 0 ? row[0] : ''}',
          invoiceDate: '${row.length > 2 ? row[2] : today()}',
          dueDate: '${row.length > 3 ? row[3] : addDays(today(), 30)}',
          poNumber: '',
          currency: row.length > 10 ? '${row[10]}' : 'USD',
          status: InvoiceStatus.draft,
          clientId: '',
          lineItems: [],
          discountType: DiscountType.flat,
          discountValue: 0,
          taxLines: [],
          shipping: 0,
          amountPaid: 0,
          paymentTerms: '',
          notes: '',
          termsConditions: '',
          signatoryName: '',
          signatoryDesignation: '',
        );

        appState.addInvoice(inv);
        count++;
      }

      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(content: Text('Imported $count ${docType}s successfully.')),
        );
      }
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  Future<void> _exportCsv(BuildContext ctx, AppState appState) async {
    try {
      final type =
          docType == 'quote' ? InvoiceType.quote : InvoiceType.invoice;
      final list = appState.invoices
          .where((i) =>
              i.type == type && i.businessId == appState.activeBusinessId)
          .toList();

      if (list.isEmpty) {
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text('No ${docType}s to export.')),
          );
        }
        return;
      }

      final buffer = StringBuffer();
      buffer.writeln(INVOICE_CSV_HEADER);
      for (final inv in list) {
        final client = inv.snapshotClient?.companyName ??
            appState.getClient(inv.clientId)?.companyName ??
            '';
        buffer.writeln(invoiceToCsvRow(inv, client));
      }

      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/${docType}s_export.csv');
      await file.writeAsString(buffer.toString());

      await Share.shareXFiles([XFile(file.path)]);
    } catch (e) {
      if (ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }
}
