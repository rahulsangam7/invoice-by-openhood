import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import 'invoice_form_screen.dart';
import 'invoice_preview_screen.dart';

// ─── Color constants ────────────────────────────────────────────────────────

const Color _slate50 = Color(0xFFF8FAFC);
const Color _slate100 = Color(0xFFF1F5F9);
const Color _slate200 = Color(0xFFE2E8F0);
const Color _slate300 = Color(0xFFCBD5E1);
const Color _slate400 = Color(0xFF94A3B8);
const Color _slate500 = Color(0xFF64748B);
const Color _slate600 = Color(0xFF475569);
const Color _slate700 = Color(0xFF334155);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate900 = Color(0xFF0F172A);

// ─── InvoiceDetailScreen ────────────────────────────────────────────────────

class InvoiceDetailScreen extends StatelessWidget {
  final String invoiceId;
  final String docType;

  const InvoiceDetailScreen({
    super.key,
    required this.invoiceId,
    required this.docType,
  });

  bool get _isInvoice => docType == 'invoice';

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final inv = appState.getInvoice(invoiceId);

    if (inv == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Not Found')),
        body: const Center(child: Text('Invoice not found.')),
      );
    }

    // Resolve business & client -- prefer snapshots, fall back to live data
    final snapBiz = inv.snapshotBusiness;
    final liveBiz = appState.getBusiness(inv.businessId);
    final bizName = snapBiz?.name ?? liveBiz?.name ?? '';
    final bizAddr = snapBiz?.address ?? liveBiz?.address ?? Address.empty();
    final bizPhone = snapBiz?.phone ?? liveBiz?.phone ?? '';
    final bizEmail = snapBiz?.email ?? liveBiz?.email ?? '';
    final bizWebsite = snapBiz?.website ?? liveBiz?.website ?? '';
    final bizTaxId = snapBiz?.taxId ?? liveBiz?.taxId ?? '';
    final bizLogo = snapBiz?.logo ?? liveBiz?.logo ?? '';
    final accentHex =
        snapBiz?.accentColor ?? liveBiz?.accentColor ?? DEFAULT_ACCENT;
    final accent = _hexToColor(accentHex);

    final snapCli = inv.snapshotClient;
    final liveCli = appState.getClient(inv.clientId);
    final cliName = snapCli?.companyName ?? liveCli?.companyName ?? '';
    final cliContact =
        snapCli?.contactPerson ?? liveCli?.contactPerson ?? '';
    final cliAddr = snapCli?.address ?? liveCli?.address ?? Address.empty();
    final cliPhone = snapCli?.phone ?? liveCli?.phone ?? '';
    final cliEmail = snapCli?.email ?? liveCli?.email ?? '';
    final cliTaxId = snapCli?.taxId ?? liveCli?.taxId ?? '';

    final totals = calcTotals(inv);
    final currencyInfo = CURRENCIES[inv.currency];
    final sym = currencyInfo?.symbol ?? '\$';
    String fmt(double v) => '${sym}${v.toStringAsFixed(2)}';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _slate800),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          inv.invoiceNumber,
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: _slate900,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: _slate600),
            tooltip: 'Share / Preview',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InvoicePreviewScreen(
                    invoiceId: inv.id,
                    docType: docType,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: _slate600),
            tooltip: 'Edit',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => InvoiceFormScreen(
                    docType: docType,
                    editInvoiceId: inv.id,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
            tooltip: 'Delete',
            onPressed: () => _confirmDelete(context, appState, inv),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ═══════════════ PAPER RENDERING ═══════════════
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Accent top bar
                  Container(height: 6, color: accent),

                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header: Logo+Business | Title
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left: logo + business info
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (bizLogo.isNotEmpty) ...[
                                    _buildLogo(bizLogo),
                                    const SizedBox(height: 8),
                                  ],
                                  Text(
                                    bizName,
                                    style: TextStyle(fontFamily: 'Inter',
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: _slate900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (bizAddr.formatted().isNotEmpty)
                                    Text(
                                      bizAddr.formatted(),
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                        height: 1.5,
                                      ),
                                    ),
                                  if (bizPhone.isNotEmpty)
                                    Text(
                                      bizPhone,
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                      ),
                                    ),
                                  if (bizEmail.isNotEmpty)
                                    Text(
                                      bizEmail,
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                      ),
                                    ),
                                  if (bizTaxId.isNotEmpty)
                                    Text(
                                      'Tax ID: $bizTaxId',
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // Right: title + status
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  _isInvoice ? 'INVOICE' : 'QUOTATION',
                                  style: TextStyle(fontFamily: 'Inter',
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                    letterSpacing: 2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                StatusPill(status: inv.status.label),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),
                        Divider(color: _slate200, height: 1),
                        const SizedBox(height: 20),

                        // ── Bill To + Invoice meta
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Bill To
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'BILL TO',
                                    style: TextStyle(fontFamily: 'Inter',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: _slate400,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    cliName.isNotEmpty
                                        ? cliName
                                        : 'No Client',
                                    style: TextStyle(fontFamily: 'Inter',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: _slate800,
                                    ),
                                  ),
                                  if (cliContact.isNotEmpty)
                                    Text(
                                      cliContact,
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                      ),
                                    ),
                                  if (cliAddr.formatted().isNotEmpty)
                                    Text(
                                      cliAddr.formatted(),
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                        height: 1.5,
                                      ),
                                    ),
                                  if (cliEmail.isNotEmpty)
                                    Text(
                                      cliEmail,
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                      ),
                                    ),
                                  if (cliTaxId.isNotEmpty)
                                    Text(
                                      'Tax ID: $cliTaxId',
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: _slate500,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // Invoice meta
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                _metaRow(
                                  _isInvoice ? 'Invoice #' : 'Quote #',
                                  inv.invoiceNumber,
                                ),
                                _metaRow('Date', formatDate(inv.invoiceDate)),
                                if (inv.dueDate.isNotEmpty)
                                  _metaRow('Due Date', formatDate(inv.dueDate)),
                                if (inv.poNumber.isNotEmpty)
                                  _metaRow('PO #', inv.poNumber),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // ── Line items table
                        _buildLineItemsTable(
                            inv.lineItems, accent, sym, inv.currency),

                        const SizedBox(height: 20),

                        // ── Summary
                        _buildSummary(inv, totals, fmt, accent),

                        const SizedBox(height: 16),

                        // ── Amount in words
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _slate50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _slate200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AMOUNT IN WORDS',
                                style: TextStyle(fontFamily: 'Inter',
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: _slate400,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                numberToWords(totals.grand, inv.currency),
                                style: TextStyle(fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: _slate700,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),
                        Divider(color: _slate200, height: 1),
                        const SizedBox(height: 16),

                        // ── Footer: payment terms, notes, T&C, signatory
                        if (inv.paymentTerms.isNotEmpty) ...[
                          _footerSection('Payment Terms', inv.paymentTerms),
                          const SizedBox(height: 12),
                        ],
                        if (inv.notes.isNotEmpty) ...[
                          _footerSection('Notes', inv.notes),
                          const SizedBox(height: 12),
                        ],
                        if (inv.termsConditions.isNotEmpty) ...[
                          _footerSection(
                              'Terms & Conditions', inv.termsConditions),
                          const SizedBox(height: 12),
                        ],
                        if (inv.signatoryName.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  width: 120,
                                  height: 1,
                                  color: _slate300,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  inv.signatoryName,
                                  style: TextStyle(fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _slate800,
                                  ),
                                ),
                                if (inv.signatoryDesignation.isNotEmpty)
                                  Text(
                                    inv.signatoryDesignation,
                                    style: TextStyle(fontFamily: 'Inter',
                                      fontSize: 11,
                                      color: _slate500,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ═══════════════ ACTION BUTTONS ═══════════════
            _buildActionButtons(context, appState, inv, accent),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ── Logo builder ─────────────────────────────────────────────────────────

  Widget _buildLogo(String logoBase64) {
    try {
      final bytes = base64Decode(logoBase64);
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          bytes,
          width: 60,
          height: 60,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }

  // ── Meta row ─────────────────────────────────────────────────────────────

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 11,
              color: _slate400,
            ),
          ),
          Text(
            value,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _slate800,
            ),
          ),
        ],
      ),
    );
  }

  // ── Line items table ─────────────────────────────────────────────────────

  Widget _buildLineItemsTable(
    List<LineItem> items,
    Color accent,
    String sym,
    String currency,
  ) {
    return Column(
      children: [
        // Header row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: accent,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'Description',
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  'Qty',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(
                width: 60,
                child: Text(
                  'Price',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  'Tax%',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(
                width: 70,
                child: Text(
                  'Total',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Data rows
        ...List.generate(items.length, (i) {
          final item = items[i];
          final lineTotal =
              round2(item.quantity * item.unitPrice);
          final isEven = i % 2 == 0;

          return Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isEven ? Colors.white : _slate50,
              border: Border(
                bottom: BorderSide(color: _slate200.withOpacity(0.5)),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.description.isNotEmpty
                            ? item.description
                            : 'Item ${i + 1}',
                        style: TextStyle(fontFamily: 'Inter',
                          fontSize: 11,
                          color: _slate800,
                        ),
                      ),
                      if (item.hsnSac.isNotEmpty)
                        Text(
                          'HSN/SAC: ${item.hsnSac}',
                          style: TextStyle(fontFamily: 'Inter',
                            fontSize: 9,
                            color: _slate400,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    '${item.quantity}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 11,
                      color: _slate700,
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: Text(
                    '${item.unitPrice.toStringAsFixed(2)}',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 11,
                      color: _slate700,
                    ),
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    item.taxPercent > 0
                        ? '${item.taxPercent}%'
                        : '-',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 11,
                      color: _slate500,
                    ),
                  ),
                ),
                SizedBox(
                  width: 70,
                  child: Text(
                    lineTotal.toStringAsFixed(2),
                    textAlign: TextAlign.right,
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _slate800,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // ── Summary ──────────────────────────────────────────────────────────────

  Widget _buildSummary(
    Invoice inv,
    InvoiceTotals totals,
    String Function(double) fmt,
    Color accent,
  ) {
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: 260,
        child: Column(
          children: [
            _summaryRow('Subtotal', fmt(totals.subtotal)),
            if (totals.disc > 0) _summaryRow('Discount', '- ${fmt(totals.disc)}'),
            _summaryRow('Taxable Amount', fmt(totals.taxable)),
            if (totals.itemTax > 0)
              _summaryRow('Item Tax', fmt(totals.itemTax)),
            ...inv.taxLines.map((t) => _summaryRow(
                  '${t.name} (${t.rate}%)',
                  fmt(round2(totals.taxable * t.rate / 100)),
                )),
            if (inv.shipping > 0)
              _summaryRow('Shipping', fmt(inv.shipping)),
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'GRAND TOTAL',
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    fmt(totals.grand),
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
            if (inv.amountPaid > 0) ...[
              const SizedBox(height: 6),
              _summaryRow('Amount Paid', fmt(inv.amountPaid)),
              _summaryRow(
                'Balance Due',
                fmt(totals.balance),
                bold: true,
                color: const Color(0xFFDC2626),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value,
      {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 11,
              color: color ?? _slate500,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: color ?? _slate800,
            ),
          ),
        ],
      ),
    );
  }

  // ── Footer section ───────────────────────────────────────────────────────

  Widget _footerSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: _slate400,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          content,
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 11,
            color: _slate600,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ── Action buttons ───────────────────────────────────────────────────────

  Widget _buildActionButtons(
    BuildContext context,
    AppState appState,
    Invoice inv,
    Color accent,
  ) {
    final buttons = <Widget>[];

    if (_isInvoice) {
      // Invoice status actions
      if (inv.status == InvoiceStatus.draft) {
        buttons.add(_actionBtn(
          context,
          'Mark as Sent',
          Icons.send_outlined,
          const Color(0xFF2563EB),
          () => _updateStatus(appState, inv, InvoiceStatus.sent),
        ));
        buttons.add(const SizedBox(height: 10));
        buttons.add(_actionBtn(
          context,
          'Mark as Paid',
          Icons.check_circle_outline,
          const Color(0xFF059669),
          () => _updateStatus(appState, inv, InvoiceStatus.paid),
        ));
      } else if (inv.status == InvoiceStatus.sent) {
        buttons.add(_actionBtn(
          context,
          'Mark as Paid',
          Icons.check_circle_outline,
          const Color(0xFF059669),
          () => _updateStatus(appState, inv, InvoiceStatus.paid),
        ));
        buttons.add(const SizedBox(height: 10));
        buttons.add(_actionBtn(
          context,
          'Revert to Draft',
          Icons.undo_outlined,
          _slate600,
          () => _updateStatus(appState, inv, InvoiceStatus.draft),
        ));
      } else if (inv.status == InvoiceStatus.paid) {
        buttons.add(_actionBtn(
          context,
          'Mark as Unpaid',
          Icons.money_off_outlined,
          const Color(0xFFDC2626),
          () => _updateStatus(appState, inv, InvoiceStatus.sent),
        ));
      }
    } else {
      // Quote status actions
      if (inv.status == InvoiceStatus.draft) {
        buttons.add(_actionBtn(
          context,
          'Mark as Sent',
          Icons.send_outlined,
          const Color(0xFF2563EB),
          () => _updateStatus(appState, inv, InvoiceStatus.sent),
        ));
      } else if (inv.status == InvoiceStatus.sent) {
        buttons.add(_actionBtn(
          context,
          'Accept & Convert to Invoice',
          Icons.check_circle_outline,
          const Color(0xFF059669),
          () {
            final newId = appState.convertQuoteToInvoice(inv.id);
            if (newId.isNotEmpty && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Quote accepted and invoice created.')),
              );
              Navigator.pop(context);
            }
          },
        ));
        buttons.add(const SizedBox(height: 10));
        buttons.add(_actionBtn(
          context,
          'Mark as Declined',
          Icons.cancel_outlined,
          const Color(0xFFDC2626),
          () => _updateStatus(appState, inv, InvoiceStatus.declined),
        ));
        buttons.add(const SizedBox(height: 10));
        buttons.add(_actionBtn(
          context,
          'Revert to Draft',
          Icons.undo_outlined,
          _slate600,
          () => _updateStatus(appState, inv, InvoiceStatus.draft),
        ));
      } else if (inv.status == InvoiceStatus.declined) {
        buttons.add(_actionBtn(
          context,
          'Reopen Quote',
          Icons.refresh_outlined,
          const Color(0xFF2563EB),
          () => _updateStatus(appState, inv, InvoiceStatus.sent),
        ));
      }
    }

    // ── Standard actions always present ──
    buttons.add(const SizedBox(height: 10));

    // Preview / Share
    buttons.add(_actionBtn(
      context,
      'Preview & Share',
      Icons.share_outlined,
      _slate600,
      () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvoicePreviewScreen(
              invoiceId: inv.id,
              docType: docType,
            ),
          ),
        );
      },
    ));
    buttons.add(const SizedBox(height: 10));

    // Edit
    buttons.add(_actionBtn(
      context,
      'Edit',
      Icons.edit_outlined,
      accent,
      () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => InvoiceFormScreen(
              docType: docType,
              editInvoiceId: inv.id,
            ),
          ),
        );
      },
    ));
    buttons.add(const SizedBox(height: 10));

    // Duplicate
    buttons.add(_actionBtn(
      context,
      'Duplicate',
      Icons.copy_outlined,
      const Color(0xFF64748B),
      () => _duplicateDocument(context, appState, inv),
    ));

    return Column(children: buttons);
  }

  Widget _actionBtn(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  void _updateStatus(AppState appState, Invoice inv, InvoiceStatus status) {
    appState.updateInvoice(inv.id, inv.copyWith(status: status));
  }

  void _duplicateDocument(BuildContext context, AppState appState, Invoice inv) {
    final isInv = inv.type == InvoiceType.invoice;
    final prefix = isInv ? 'INV' : 'QUO';
    final nextNum = isInv ? appState.nextInvoiceNum : appState.nextQuoteNum;
    final number = '$prefix-${nextNum.toString().padLeft(4, '0')}';

    final duplicate = inv.copyWith(
      id: uid(),
      invoiceNumber: number,
      invoiceDate: today(),
      dueDate: addDays(today(), 30),
      status: InvoiceStatus.draft,
      amountPaid: 0,
    );

    // addInvoice bumps the counter atomically
    appState.addInvoice(duplicate);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Duplicated as $number')),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(
            invoiceId: duplicate.id,
            docType: docType,
          ),
        ),
      );
    }
  }

  void _confirmDelete(
      BuildContext context, AppState appState, Invoice inv) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete'),
        content: Text(
          'Are you sure you want to delete ${inv.invoiceNumber}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              appState.deleteInvoice(inv.id);
              Navigator.pop(context);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFDC2626)),
            ),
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
