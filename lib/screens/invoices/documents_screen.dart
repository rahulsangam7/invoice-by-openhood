import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import '../../main.dart';
import 'invoice_detail_screen.dart';
import 'invoice_form_screen.dart';
import 'invoice_preview_screen.dart';

// ─── Color constants ────────────────────────────────────────────────────────

const Color _slate50 = Color(0xFFF8FAFC);
const Color _slate100 = Color(0xFFF1F5F9);
const Color _slate200 = Color(0xFFE2E8F0);
const Color _slate400 = Color(0xFF94A3B8);
const Color _slate500 = Color(0xFF64748B);
const Color _slate600 = Color(0xFF475569);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate900 = Color(0xFF0F172A);

// ─── Filter chips ───────────────────────────────────────────────────────────

enum DocFilter { all, invoices, quotes, drafts, overdue, paid }

extension DocFilterExt on DocFilter {
  String get label {
    switch (this) {
      case DocFilter.all: return 'All';
      case DocFilter.invoices: return 'Invoices';
      case DocFilter.quotes: return 'Quotes';
      case DocFilter.drafts: return 'Drafts';
      case DocFilter.overdue: return 'Overdue';
      case DocFilter.paid: return 'Paid';
    }
  }
}

// ─── DocumentsScreen ────────────────────────────────────────────────────────

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  DocFilter _filter = DocFilter.all;

  List<Invoice> _applyFilter(List<Invoice> docs) {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    switch (_filter) {
      case DocFilter.all:
        return docs;
      case DocFilter.invoices:
        return docs.where((d) => d.type == InvoiceType.invoice).toList();
      case DocFilter.quotes:
        return docs.where((d) => d.type == InvoiceType.quote).toList();
      case DocFilter.drafts:
        return docs.where((d) => d.status == InvoiceStatus.draft).toList();
      case DocFilter.overdue:
        return docs.where((d) {
          if (d.status != InvoiceStatus.sent || d.dueDate.isEmpty) return false;
          try {
            return DateTime.parse(d.dueDate).isBefore(todayDate);
          } catch (_) {
            return false;
          }
        }).toList();
      case DocFilter.paid:
        return docs
            .where((d) =>
                d.status == InvoiceStatus.paid ||
                d.status == InvoiceStatus.accepted)
            .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final accent = Theme.of(context).primaryColor;
    final allDocs = appState.activeDocuments;
    final filtered = _applyFilter(allDocs);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Documents',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: _slate900,
          ),
        ),
        centerTitle: false,
        actions: const [
          BusinessSwitcherChip(),
          SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: DocFilter.values.map((f) {
                final isSelected = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      f.label,
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : _slate600,
                      ),
                    ),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _filter = f),
                    backgroundColor: _slate100,
                    selectedColor: accent,
                    checkmarkColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? accent : _slate200,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          // Document list
          Expanded(
            child: filtered.isEmpty
                ? _buildEmptyState(context, accent)
                : _buildDocList(filtered, appState),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, Color accent) {
    final isFiltered = _filter != DocFilter.all;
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
              child: const Icon(
                Icons.description_outlined,
                size: 40,
                color: _slate400,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isFiltered ? 'No matching documents' : 'No Documents Yet',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _slate800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Try a different filter.'
                  : 'Create your first invoice or quote to get started.',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                color: _slate500,
                height: 1.5,
              ),
            ),
            if (!isFiltered) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const InvoiceFormScreen(docType: 'invoice'),
                  ));
                },
                icon: const Icon(Icons.add, size: 18),
                label: Text('Create Invoice',
                    style: TextStyle(fontFamily: 'Inter',
                        fontSize: 14, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDocList(List<Invoice> docs, AppState appState) {
    // Sort by date descending
    docs.sort((a, b) => b.invoiceDate.compareTo(a.invoiceDate));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final inv = docs[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _DocumentCard(invoice: inv, appState: appState),
        );
      },
    );
  }
}

// ─── Document Card ──────────────────────────────────────────────────────────

class _DocumentCard extends StatelessWidget {
  final Invoice invoice;
  final AppState appState;

  const _DocumentCard({required this.invoice, required this.appState});

  @override
  Widget build(BuildContext context) {
    final client = invoice.snapshotClient;
    final liveClient = appState.getClient(invoice.clientId);
    final clientName =
        client?.companyName ?? liveClient?.companyName ?? 'No Client';

    final totals = calcTotals(invoice);
    final currencyInfo = CURRENCIES[invoice.currency];
    final sym = currencyInfo?.symbol ?? '\$';
    final grandStr = '$sym${totals.grand.toStringAsFixed(2)}';

    // Determine status label
    String displayStatus = invoice.status.label;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    if (invoice.status == InvoiceStatus.sent &&
        invoice.dueDate.isNotEmpty &&
        invoice.type == InvoiceType.invoice) {
      try {
        final due = DateTime.parse(invoice.dueDate);
        if (due.isBefore(todayDate)) displayStatus = 'Overdue';
      } catch (_) {}
    }

    final docType =
        invoice.type == InvoiceType.invoice ? 'invoice' : 'quote';
    final isQuote = invoice.type == InvoiceType.quote;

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
              // Row 1: Number + type badge + status pill
              Row(
                children: [
                  // Type indicator
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isQuote
                          ? const Color(0xFFF5F3FF)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isQuote ? 'QUO' : 'INV',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isQuote
                            ? const Color(0xFF7C3AED)
                            : const Color(0xFF2563EB),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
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
              // Row 2: Client name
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
              // Row 3: Due date + grand total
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
                  Text(
                    grandStr,
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _slate900,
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
