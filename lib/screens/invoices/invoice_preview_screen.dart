import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';

// ─── Color constants ────────────────────────────────────────────────────────

const Color _slate600 = Color(0xFF475569);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate900 = Color(0xFF0F172A);

// ─── InvoicePreviewScreen ───────────────────────────────────────────────────

class InvoicePreviewScreen extends StatelessWidget {
  final String invoiceId;
  final String docType;

  const InvoicePreviewScreen({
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
        body: const Center(child: Text('Document not found.')),
      );
    }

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
          'Preview',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: _slate900,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print_outlined, color: _slate600),
            tooltip: 'Print / PDF',
            onPressed: () async {
              await Printing.layoutPdf(
                onLayout: (_) => _generatePdf(appState, inv),
                name: inv.invoiceNumber,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined, color: _slate600),
            tooltip: 'Share',
            onPressed: () => _sharePdf(context, appState, inv),
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) => _generatePdf(appState, inv),
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        pdfFileName: '${inv.invoiceNumber}.pdf',
      ),
    );
  }

  // ── Share PDF ────────────────────────────────────────────────────────────

  Future<void> _sharePdf(
      BuildContext context, AppState appState, Invoice inv) async {
    try {
      final bytes = await _generatePdf(appState, inv);
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/${inv.invoiceNumber}.pdf');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles([XFile(file.path)]);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to share: $e')),
        );
      }
    }
  }

  // ── PDF generation ───────────────────────────────────────────────────────

  Future<Uint8List> _generatePdf(AppState appState, Invoice inv) async {
    final pdf = pw.Document();

    // Resolve business & client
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

    final snapCli = inv.snapshotClient;
    final liveCli = appState.getClient(inv.clientId);
    final cliName = snapCli?.companyName ?? liveCli?.companyName ?? '';
    final cliContact = snapCli?.contactPerson ?? liveCli?.contactPerson ?? '';
    final cliAddr = snapCli?.address ?? liveCli?.address ?? Address.empty();
    final cliPhone = snapCli?.phone ?? liveCli?.phone ?? '';
    final cliEmail = snapCli?.email ?? liveCli?.email ?? '';
    final cliTaxId = snapCli?.taxId ?? liveCli?.taxId ?? '';

    // Parse accent color for PDF
    final rgb = hexToRgb(accentHex);
    final accentPdf = PdfColor.fromInt(
      (0xFF000000) |
          (rgb[0] << 16) |
          (rgb[1] << 8) |
          rgb[2],
    );
    final accentLightPdf = PdfColor.fromInt(
      (0xFF000000) |
          (((rgb[0] + (255 - rgb[0]) * 0.92).round()) << 16) |
          (((rgb[1] + (255 - rgb[1]) * 0.92).round()) << 8) |
          ((rgb[2] + (255 - rgb[2]) * 0.92).round()),
    );

    // Totals
    final totals = calcTotals(inv);
    final currencyInfo = CURRENCIES[inv.currency];
    final sym = currencyInfo?.symbol ?? '\$';
    String fmt(double v) => '$sym${v.toStringAsFixed(2)}';

    // Logo image
    pw.Widget? logoWidget;
    if (bizLogo.isNotEmpty) {
      try {
        final bytes = base64Decode(bizLogo);
        final image = pw.MemoryImage(bytes);
        logoWidget = pw.Image(image, width: 60, height: 60, fit: pw.BoxFit.contain);
      } catch (_) {}
    }

    // Load bundled fonts (Noto Sans for full Unicode/currency symbol support)
    final fontData = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final fontBoldData = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
    final font = pw.Font.ttf(fontData);
    final fontBold = pw.Font.ttf(fontBoldData);

    final baseStyle = pw.TextStyle(font: font, fontSize: 9);
    final boldStyle = pw.TextStyle(font: fontBold, fontSize: 9);
    final smallStyle = pw.TextStyle(font: font, fontSize: 8, color: PdfColors.grey600);
    final titleStyle = pw.TextStyle(
      font: fontBold,
      fontSize: 22,
      color: accentPdf,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(0),
        build: (ctx) {
          return [
            // ── Accent top bar
            pw.Container(
              height: 6,
              color: accentPdf,
            ),

            pw.Padding(
              padding: const pw.EdgeInsets.all(32),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // ── Header row
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      // Left: logo + business info
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            if (logoWidget != null) ...[
                              logoWidget,
                              pw.SizedBox(height: 8),
                            ],
                            pw.Text(bizName,
                                style: pw.TextStyle(
                                    font: fontBold, fontSize: 14)),
                            pw.SizedBox(height: 4),
                            if (bizAddr.formatted().isNotEmpty)
                              pw.Text(bizAddr.formatted(), style: smallStyle),
                            if (bizPhone.isNotEmpty)
                              pw.Text(bizPhone, style: smallStyle),
                            if (bizEmail.isNotEmpty)
                              pw.Text(bizEmail, style: smallStyle),
                            if (bizWebsite.isNotEmpty)
                              pw.Text(bizWebsite, style: smallStyle),
                            if (bizTaxId.isNotEmpty)
                              pw.Text('Tax ID: $bizTaxId', style: smallStyle),
                          ],
                        ),
                      ),
                      // Right: title
                      pw.Text(
                        _isInvoice ? 'INVOICE' : 'QUOTATION',
                        style: titleStyle,
                      ),
                    ],
                  ),

                  pw.SizedBox(height: 24),
                  pw.Divider(color: PdfColors.grey300),
                  pw.SizedBox(height: 16),

                  // ── Bill To + Meta
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('BILL TO',
                                style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 8,
                                  color: PdfColors.grey500,
                                )),
                            pw.SizedBox(height: 4),
                            pw.Text(
                                cliName.isNotEmpty ? cliName : 'No Client',
                                style: boldStyle),
                            if (cliContact.isNotEmpty)
                              pw.Text(cliContact, style: smallStyle),
                            if (cliAddr.formatted().isNotEmpty)
                              pw.Text(cliAddr.formatted(), style: smallStyle),
                            if (cliPhone.isNotEmpty)
                              pw.Text(cliPhone, style: smallStyle),
                            if (cliEmail.isNotEmpty)
                              pw.Text(cliEmail, style: smallStyle),
                            if (cliTaxId.isNotEmpty)
                              pw.Text('Tax ID: $cliTaxId', style: smallStyle),
                          ],
                        ),
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          _pdfMeta(
                            _isInvoice ? 'Invoice #' : 'Quote #',
                            inv.invoiceNumber,
                            font,
                            fontBold,
                          ),
                          _pdfMeta('Date', formatDate(inv.invoiceDate), font, fontBold),
                          if (inv.dueDate.isNotEmpty)
                            _pdfMeta(
                                'Due Date', formatDate(inv.dueDate), font, fontBold),
                          if (inv.poNumber.isNotEmpty)
                            _pdfMeta('PO #', inv.poNumber, font, fontBold),
                          _pdfMeta('Status', inv.status.label, font, fontBold),
                        ],
                      ),
                    ],
                  ),

                  pw.SizedBox(height: 20),

                  // ── Line items table
                  _buildPdfTable(
                    inv.lineItems,
                    accentPdf,
                    accentLightPdf,
                    sym,
                    font,
                    fontBold,
                  ),

                  pw.SizedBox(height: 16),

                  // ── Summary
                  pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.SizedBox(
                      width: 220,
                      child: pw.Column(
                        children: [
                          _pdfSumRow('Subtotal', fmt(totals.subtotal), font, fontBold),
                          if (totals.disc > 0)
                            _pdfSumRow(
                                'Discount', '- ${fmt(totals.disc)}', font, fontBold),
                          _pdfSumRow(
                              'Taxable Amount', fmt(totals.taxable), font, fontBold),
                          if (totals.itemTax > 0)
                            _pdfSumRow(
                                'Item Tax', fmt(totals.itemTax), font, fontBold),
                          ...inv.taxLines.map((t) => _pdfSumRow(
                                '${t.name} (${t.rate}%)',
                                fmt(round2(totals.taxable * t.rate / 100)),
                                font,
                                fontBold,
                              )),
                          if (inv.shipping > 0)
                            _pdfSumRow('Shipping', fmt(inv.shipping), font, fontBold),
                          pw.SizedBox(height: 8),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: pw.BoxDecoration(
                              color: accentLightPdf,
                              borderRadius:
                                  pw.BorderRadius.circular(4),
                            ),
                            child: pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text('GRAND TOTAL',
                                    style: pw.TextStyle(
                                      font: fontBold,
                                      fontSize: 10,
                                      color: accentPdf,
                                    )),
                                pw.Text(fmt(totals.grand),
                                    style: pw.TextStyle(
                                      font: fontBold,
                                      fontSize: 14,
                                      color: accentPdf,
                                    )),
                              ],
                            ),
                          ),
                          if (inv.amountPaid > 0) ...[
                            pw.SizedBox(height: 4),
                            _pdfSumRow(
                                'Amount Paid', fmt(inv.amountPaid), font, fontBold),
                            _pdfSumRow('Balance Due', fmt(totals.balance), font,
                                fontBold,
                                color: PdfColors.red),
                          ],
                        ],
                      ),
                    ),
                  ),

                  pw.SizedBox(height: 12),

                  // ── Amount in words
                  pw.Container(
                    width: double.infinity,
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.grey100,
                      borderRadius: pw.BorderRadius.circular(4),
                      border: pw.Border.all(color: PdfColors.grey300),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('AMOUNT IN WORDS',
                            style: pw.TextStyle(
                              font: fontBold,
                              fontSize: 7,
                              color: PdfColors.grey500,
                            )),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          numberToWords(totals.grand, inv.currency),
                          style: pw.TextStyle(
                            font: font,
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  pw.SizedBox(height: 20),
                  pw.Divider(color: PdfColors.grey300),
                  pw.SizedBox(height: 12),

                  // ── Footer sections
                  if (inv.paymentTerms.isNotEmpty)
                    _pdfFooter('Payment Terms', inv.paymentTerms, font, fontBold),
                  if (inv.notes.isNotEmpty)
                    _pdfFooter('Notes', inv.notes, font, fontBold),
                  if (inv.termsConditions.isNotEmpty)
                    _pdfFooter(
                        'Terms & Conditions', inv.termsConditions, font, fontBold),

                  // ── Signatory
                  if (inv.signatoryName.isNotEmpty) ...[
                    pw.SizedBox(height: 24),
                    pw.Align(
                      alignment: pw.Alignment.centerRight,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Container(
                            width: 100,
                            height: 0.5,
                            color: PdfColors.grey400,
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(inv.signatoryName,
                              style: pw.TextStyle(
                                  font: fontBold, fontSize: 10)),
                          if (inv.signatoryDesignation.isNotEmpty)
                            pw.Text(inv.signatoryDesignation,
                                style: smallStyle),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  // ── PDF table ────────────────────────────────────────────────────────────

  pw.Widget _buildPdfTable(
    List<LineItem> items,
    PdfColor accent,
    PdfColor accentLight,
    String sym,
    pw.Font font,
    pw.Font fontBold,
  ) {
    final headerStyle = pw.TextStyle(
      font: fontBold,
      fontSize: 8,
      color: PdfColors.white,
    );
    final cellStyle = pw.TextStyle(font: font, fontSize: 8);
    final cellBold = pw.TextStyle(font: fontBold, fontSize: 8);

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FixedColumnWidth(35),
        2: const pw.FixedColumnWidth(50),
        3: const pw.FixedColumnWidth(35),
        4: const pw.FixedColumnWidth(60),
      },
      children: [
        // Header
        pw.TableRow(
          decoration: pw.BoxDecoration(color: accent),
          children: [
            _pdfCell('Description', headerStyle, align: pw.TextAlign.left),
            _pdfCell('Qty', headerStyle),
            _pdfCell('Price', headerStyle),
            _pdfCell('Tax%', headerStyle),
            _pdfCell('Total', headerStyle),
          ],
        ),
        // Data rows
        ...List.generate(items.length, (i) {
          final item = items[i];
          final lineTotal = round2(item.quantity * item.unitPrice);
          final bg = i % 2 == 0 ? PdfColors.white : accentLight;

          return pw.TableRow(
            decoration: pw.BoxDecoration(color: bg),
            children: [
              _pdfCell(
                item.description.isNotEmpty ? item.description : 'Item ${i + 1}',
                cellStyle,
                align: pw.TextAlign.left,
                sub: item.hsnSac.isNotEmpty ? 'HSN: ${item.hsnSac}' : null,
                subStyle: pw.TextStyle(
                    font: font, fontSize: 7, color: PdfColors.grey500),
              ),
              _pdfCell('${item.quantity}', cellStyle),
              _pdfCell(item.unitPrice.toStringAsFixed(2), cellStyle),
              _pdfCell(
                item.taxPercent > 0 ? '${item.taxPercent}%' : '-',
                cellStyle,
              ),
              _pdfCell(lineTotal.toStringAsFixed(2), cellBold),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _pdfCell(
    String text,
    pw.TextStyle style, {
    pw.TextAlign align = pw.TextAlign.right,
    String? sub,
    pw.TextStyle? subStyle,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Column(
        crossAxisAlignment: align == pw.TextAlign.left
            ? pw.CrossAxisAlignment.start
            : pw.CrossAxisAlignment.end,
        children: [
          pw.Text(text, style: style, textAlign: align),
          if (sub != null)
            pw.Text(sub, style: subStyle, textAlign: align),
        ],
      ),
    );
  }

  // ── PDF meta row ─────────────────────────────────────────────────────────

  pw.Widget _pdfMeta(
      String label, String value, pw.Font font, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text('$label: ',
              style: pw.TextStyle(
                  font: font, fontSize: 8, color: PdfColors.grey500)),
          pw.Text(value,
              style: pw.TextStyle(font: fontBold, fontSize: 8)),
        ],
      ),
    );
  }

  // ── PDF summary row ──────────────────────────────────────────────────────

  pw.Widget _pdfSumRow(
    String label,
    String value,
    pw.Font font,
    pw.Font fontBold, {
    PdfColor? color,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                font: font,
                fontSize: 8,
                color: color ?? PdfColors.grey600,
              )),
          pw.Text(value,
              style: pw.TextStyle(
                font: fontBold,
                fontSize: 9,
                color: color ?? PdfColors.grey800,
              )),
        ],
      ),
    );
  }

  // ── PDF footer section ───────────────────────────────────────────────────

  pw.Widget _pdfFooter(
      String title, String content, pw.Font font, pw.Font fontBold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title.toUpperCase(),
              style: pw.TextStyle(
                font: fontBold,
                fontSize: 7,
                color: PdfColors.grey500,
              )),
          pw.SizedBox(height: 2),
          pw.Text(content,
              style: pw.TextStyle(
                font: font,
                fontSize: 8,
                color: PdfColors.grey700,
              )),
        ],
      ),
    );
  }
}
