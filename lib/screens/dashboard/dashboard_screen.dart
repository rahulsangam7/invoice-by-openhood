import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../main.dart';
import '../business/business_list_screen.dart';
import '../business/business_form_screen.dart';
import '../invoices/invoice_form_screen.dart';
import '../invoices/invoice_detail_screen.dart';

// ---------------------------------------------------------------------------
// Color constants
// ---------------------------------------------------------------------------
const _emerald50 = Color(0xFFecfdf5);
const _emerald600 = Color(0xFF059669);
const _emerald700 = Color(0xFF047857);

const _blue50 = Color(0xFFeff6ff);
const _blue600 = Color(0xFF2563eb);

const _red50 = Color(0xFFfef2f2);
const _red500 = Color(0xFFef4444);
const _red600 = Color(0xFFdc2626);

const _slate50 = Color(0xFFf8fafc);
const _slate100 = Color(0xFFf1f5f9);
const _slate200 = Color(0xFFe2e8f0);
const _slate400 = Color(0xFF94a3b8);
const _slate500 = Color(0xFF64748b);
const _slate800 = Color(0xFF1e293b);
const _slate900 = Color(0xFF0f172a);

const _paidColor = Color(0xFF059669);
const _sentColor = Color(0xFF2563eb);
const _draftColor = Color(0xFF94a3b8);
const _overdueColor = Color(0xFFdc2626);

// ---------------------------------------------------------------------------
// Dashboard Screen
// ---------------------------------------------------------------------------

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  OverlayEntry? _businessDropdownOverlay;
  final LayerLink _businessDropdownLink = LayerLink();

  @override
  void dispose() {
    _removeDropdown();
    super.dispose();
  }

  void _removeDropdown() {
    _businessDropdownOverlay?.remove();
    _businessDropdownOverlay = null;
  }

  void _toggleBusinessDropdown(AppState appState) {
    if (_businessDropdownOverlay != null) {
      _removeDropdown();
      return;
    }

    _businessDropdownOverlay = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Tap-away backdrop
          Positioned.fill(
            child: GestureDetector(
              onTap: _removeDropdown,
              behavior: HitTestBehavior.opaque,
              child: const SizedBox.expand(),
            ),
          ),
          // Dropdown menu
          Positioned(
            width: 280,
            child: CompositedTransformFollower(
              link: _businessDropdownLink,
              showWhenUnlinked: false,
              offset: const Offset(0, 44),
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: appState.businesses.map((biz) {
                      final isActive = biz.id == appState.activeBusinessId;
                      final accentHex = biz.accentColor.isNotEmpty
                          ? biz.accentColor
                          : '#6366f1';
                      final accentColor = _hexToColor(accentHex);
                      final currencyInfo = CURRENCIES[biz.currency];
                      final currencyLabel =
                          currencyInfo != null ? biz.currency : 'USD';

                      return InkWell(
                        onTap: () {
                          appState.setActiveBusiness(biz.id);
                          _removeDropdown();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      biz.name.isNotEmpty
                                          ? biz.name
                                          : 'Unnamed Business',
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: _slate900,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      currencyLabel,
                                      style: TextStyle(fontFamily: 'Inter',
                                        fontSize: 12,
                                        color: _slate400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isActive)
                                const Icon(Icons.check,
                                    size: 18, color: _emerald600),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    Overlay.of(context).insert(_businessDropdownOverlay!);
  }

  // -------------------------------------------------------------------------
  // Formatting helpers
  // -------------------------------------------------------------------------

  String _formatAmount(double amount, String currencyCode) {
    final info = CURRENCIES[currencyCode];
    final sym = info?.symbol ?? '\$';
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return '$sym${formatter.format(amount)}';
  }

  Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    if (h.length != 6) return const Color(0xFF6366f1);
    return Color(int.parse('FF$h', radix: 16));
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, appState, _) {
        final biz = appState.activeBusiness;
        final invoices = appState.activeInvoices;
        final quotes = appState.activeQuotes;
        final clients = appState.activeClients;
        final accentHex =
            biz.accentColor.isNotEmpty ? biz.accentColor : '#6366f1';
        final accentColor = _hexToColor(accentHex);

        return Scaffold(
          backgroundColor: _slate50,
          body: SafeArea(
            child: Column(
              children: [
                _buildAppBar(appState, biz, accentColor),
                Expanded(
                  child: biz.name.isEmpty
                      ? _buildSetupPrompt(accentColor, appState)
                      : _buildBody(
                          appState, biz, invoices, quotes, clients, accentColor),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // 1. Custom AppBar
  // -------------------------------------------------------------------------

  Widget _buildAppBar(
      AppState appState, BusinessProfile biz, Color accentColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Business logo / initial + name dropdown
          CompositedTransformTarget(
            link: _businessDropdownLink,
            child: GestureDetector(
              onTap: () => _toggleBusinessDropdown(appState),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Logo or initial
                  if (biz.logo.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        _base64ToBytes(biz.logo),
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _buildInitialAvatar(biz, accentColor),
                      ),
                    )
                  else
                    _buildInitialAvatar(biz, accentColor),
                  const SizedBox(width: 10),
                  Text(
                    biz.name.isNotEmpty ? biz.name : 'Select Business',
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _slate900,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down,
                      size: 20, color: _slate500),
                ],
              ),
            ),
          ),
          const Spacer(),
          const BusinessSwitcherChip(),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildInitialAvatar(BusinessProfile biz, Color accentColor) {
    final initial =
        biz.name.isNotEmpty ? biz.name[0].toUpperCase() : 'B';
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: accentColor,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Setup prompt (no business name)
  // -------------------------------------------------------------------------

  Widget _buildSetupPrompt(Color accentColor, AppState appState) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.business_center_outlined,
                  size: 56, color: _slate400),
              const SizedBox(height: 16),
              Text(
                'Set up your business',
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: _slate800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Add your business details to start creating invoices.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: _slate500),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => BusinessFormScreen(businessId: appState.activeBusiness.id),
                  ));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  'Get Started',
                  style: TextStyle(fontFamily: 'Inter',
                      fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Main body
  // -------------------------------------------------------------------------

  Widget _buildBody(
    AppState appState,
    BusinessProfile biz,
    List<Invoice> invoices,
    List<Invoice> quotes,
    List<Client> clients,
    Color accentColor,
  ) {
    final currency = biz.currency;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);

    // Compute stats
    double revenueTotal = 0;
    int revenueCount = 0;
    double outstandingTotal = 0;
    int outstandingCount = 0;
    double overdueTotal = 0;
    int overdueCount = 0;
    double draftTotal = 0;
    int draftCount = 0;

    // Status distribution counts
    int paidCount = 0;
    int sentCount = 0;
    int draftStatusCount = 0;
    int overdueStatusCount = 0;

    for (final inv in invoices) {
      final totals = calcTotals(inv);
      final status = inv.status;

      if (status == InvoiceStatus.paid) {
        revenueTotal += totals.grand;
        revenueCount++;
        paidCount++;
      } else if (status == InvoiceStatus.sent) {
        // Check overdue
        bool isOverdue = false;
        if (inv.dueDate.isNotEmpty) {
          try {
            final due = DateTime.parse(inv.dueDate);
            if (due.isBefore(todayDate)) {
              isOverdue = true;
            }
          } catch (_) {}
        }

        if (isOverdue) {
          overdueTotal += totals.balance;
          overdueCount++;
          overdueStatusCount++;
        } else {
          outstandingTotal += totals.balance;
          outstandingCount++;
          sentCount++;
        }
      } else if (status == InvoiceStatus.draft) {
        draftTotal += totals.grand;
        draftCount++;
        draftStatusCount++;
      }
    }

    // Monthly revenue (last 6 months)
    final monthlyRevenue = _calcMonthlyRevenue(invoices, now);

    final hasContent = invoices.isNotEmpty || quotes.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Continue Work section (recent drafts)
          _buildContinueWork(appState, invoices, quotes, accentColor),

          if (hasContent) ...[
            // Stats grid
            _buildStatsGrid(
              currency: currency,
              revenueTotal: revenueTotal,
              revenueCount: revenueCount,
              outstandingTotal: outstandingTotal,
              outstandingCount: outstandingCount,
              overdueTotal: overdueTotal,
              overdueCount: overdueCount,
              draftTotal: draftTotal,
              draftCount: draftCount,
            ),
            const SizedBox(height: 16),

            // Quick counts row
            _buildQuickCounts(invoices.length, quotes.length, clients.length),
            const SizedBox(height: 16),

            // Monthly revenue chart
            _buildMonthlyRevenueChart(monthlyRevenue, currency, accentColor),
            const SizedBox(height: 16),

            // Invoice status distribution
            _buildStatusDistribution(
              paidCount: paidCount,
              sentCount: sentCount,
              draftCount: draftStatusCount,
              overdueCount: overdueStatusCount,
            ),
            const SizedBox(height: 24),
          ] else
            _buildEmptyState(accentColor),

          // Footer
          _buildFooter(accentColor),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Continue Work section
  // -------------------------------------------------------------------------

  Widget _buildContinueWork(
    AppState appState,
    List<Invoice> invoices,
    List<Invoice> quotes,
    Color accentColor,
  ) {
    // Show recent drafts (up to 3)
    final allDocs = [...invoices, ...quotes];
    final drafts = allDocs
        .where((d) => d.status == InvoiceStatus.draft)
        .toList()
      ..sort((a, b) => b.invoiceDate.compareTo(a.invoiceDate));
    final recent = drafts.take(3).toList();

    if (recent.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.edit_note, size: 18, color: _slate500),
            const SizedBox(width: 8),
            Text(
              'Continue Work',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _slate800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...recent.map((inv) {
          final client = inv.snapshotClient;
          final liveClient = appState.getClient(inv.clientId);
          final clientName =
              client?.companyName ?? liveClient?.companyName ?? 'No Client';
          final totals = calcTotals(inv);
          final sym = CURRENCIES[inv.currency]?.symbol ?? '\$';
          final docType = inv.type == InvoiceType.invoice ? 'invoice' : 'quote';
          final isQuote = inv.type == InvoiceType.quote;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => InvoiceFormScreen(
                    docType: docType,
                    editInvoiceId: inv.id,
                  ),
                ));
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _slate200),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isQuote
                            ? const Color(0xFFF5F3FF)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isQuote ? 'QUO' : 'INV',
                        style: TextStyle(fontFamily: 'Inter',
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: isQuote
                              ? const Color(0xFF7C3AED)
                              : const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${inv.invoiceNumber} - $clientName',
                            style: TextStyle(fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _slate800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '$sym${totals.grand.toStringAsFixed(2)}',
                            style: TextStyle(fontFamily: 'Inter',
                              fontSize: 12,
                              color: _slate500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 20, color: _slate400),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // 3. Stats Grid (2x2)
  // -------------------------------------------------------------------------

  Widget _buildStatsGrid({
    required String currency,
    required double revenueTotal,
    required int revenueCount,
    required double outstandingTotal,
    required int outstandingCount,
    required double overdueTotal,
    required int overdueCount,
    required double draftTotal,
    required int draftCount,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.trending_up,
                label: 'Revenue',
                amount: _formatAmount(revenueTotal, currency),
                count: '$revenueCount paid',
                bgColor: _emerald50,
                borderColor: _emerald600,
                iconColor: _emerald600,
                textColor: _emerald700,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.attach_money,
                label: 'Outstanding',
                amount: _formatAmount(outstandingTotal, currency),
                count: '$outstandingCount sent',
                bgColor: _blue50,
                borderColor: _blue600,
                iconColor: _blue600,
                textColor: _blue600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.access_time,
                label: 'Overdue',
                amount: _formatAmount(overdueTotal, currency),
                count: '$overdueCount overdue',
                bgColor: _red50,
                borderColor: _red500,
                iconColor: _red500,
                textColor: _red600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                icon: Icons.description_outlined,
                label: 'Drafts',
                amount: _formatAmount(draftTotal, currency),
                count: '$draftCount drafts',
                bgColor: _slate50,
                borderColor: _slate400,
                iconColor: _slate500,
                textColor: _slate500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String amount,
    required String count,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _slate900,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            count,
            style: TextStyle(fontFamily: 'Inter',fontSize: 12, color: _slate400),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // 4. Quick Counts Row
  // -------------------------------------------------------------------------

  Widget _buildQuickCounts(int invoiceCount, int quoteCount, int clientCount) {
    return Row(
      children: [
        Expanded(child: _buildCountCard('$invoiceCount', 'Invoices')),
        const SizedBox(width: 12),
        Expanded(child: _buildCountCard('$quoteCount', 'Quotes')),
        const SizedBox(width: 12),
        Expanded(child: _buildCountCard('$clientCount', 'Clients')),
      ],
    );
  }

  Widget _buildCountCard(String number, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            number,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: _slate900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(fontFamily: 'Inter',fontSize: 13, color: _slate500),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // 5. Monthly Revenue Chart
  // -------------------------------------------------------------------------

  Map<String, double> _calcMonthlyRevenue(
      List<Invoice> invoices, DateTime now) {
    final months = <String, double>{};

    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final key = DateFormat('yyyy-MM').format(month);
      months[key] = 0;
    }

    for (final inv in invoices) {
      if (inv.status != InvoiceStatus.paid) continue;
      if (inv.invoiceDate.isEmpty) continue;
      try {
        final date = DateTime.parse(inv.invoiceDate);
        final key = DateFormat('yyyy-MM').format(date);
        if (months.containsKey(key)) {
          final totals = calcTotals(inv);
          months[key] = months[key]! + totals.grand;
        }
      } catch (_) {}
    }

    return months;
  }

  Widget _buildMonthlyRevenueChart(
    Map<String, double> monthlyRevenue,
    String currency,
    Color accentColor,
  ) {
    final entries = monthlyRevenue.entries.toList();
    final values = entries.map((e) => e.value).toList();
    final maxVal = values.isEmpty
        ? 1.0
        : values.reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart, size: 18, color: _slate500),
              const SizedBox(width: 8),
              Text(
                'Monthly Revenue',
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _slate800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: entries.map((entry) {
                final proportion = entry.value / maxVal;
                final barHeight = (proportion * 140).clamp(4.0, 140.0);
                final monthLabel = _monthKeyToLabel(entry.key);

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Amount label
                        Text(
                          _formatCompactAmount(entry.value, currency),
                          style: TextStyle(fontFamily: 'Inter',
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            color: _slate500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        // Bar
                        Container(
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: accentColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Month label
                        Text(
                          monthLabel,
                          style: TextStyle(fontFamily: 'Inter',
                            fontSize: 11,
                            color: _slate500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  String _monthKeyToLabel(String key) {
    try {
      final date = DateTime.parse('$key-01');
      return DateFormat('MMM').format(date);
    } catch (_) {
      return key;
    }
  }

  String _formatCompactAmount(double amount, String currency) {
    final info = CURRENCIES[currency];
    final sym = info?.symbol ?? '\$';
    if (amount >= 1000000) {
      return '$sym${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '$sym${(amount / 1000).toStringAsFixed(1)}K';
    } else if (amount == 0) {
      return '${sym}0';
    }
    return '$sym${amount.toStringAsFixed(0)}';
  }

  // -------------------------------------------------------------------------
  // 6. Invoice Status Distribution
  // -------------------------------------------------------------------------

  Widget _buildStatusDistribution({
    required int paidCount,
    required int sentCount,
    required int draftCount,
    required int overdueCount,
  }) {
    final total = paidCount + sentCount + draftCount + overdueCount;
    if (total == 0) return const SizedBox.shrink();

    final paidFrac = paidCount / total;
    final sentFrac = sentCount / total;
    final draftFrac = draftCount / total;
    final overdueFrac = overdueCount / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Invoice Status Distribution',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _slate800,
            ),
          ),
          const SizedBox(height: 16),
          // Stacked horizontal bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  if (paidFrac > 0)
                    Expanded(
                      flex: (paidFrac * 1000).round(),
                      child: Container(color: _paidColor),
                    ),
                  if (sentFrac > 0)
                    Expanded(
                      flex: (sentFrac * 1000).round(),
                      child: Container(color: _sentColor),
                    ),
                  if (draftFrac > 0)
                    Expanded(
                      flex: (draftFrac * 1000).round(),
                      child: Container(color: _draftColor),
                    ),
                  if (overdueFrac > 0)
                    Expanded(
                      flex: (overdueFrac * 1000).round(),
                      child: Container(color: _overdueColor),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Legend
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _buildLegendItem('Paid', paidCount, _paidColor),
              _buildLegendItem('Sent', sentCount, _sentColor),
              _buildLegendItem('Draft', draftCount, _draftColor),
              _buildLegendItem('Overdue', overdueCount, _overdueColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ($count)',
          style: TextStyle(fontFamily: 'Inter',fontSize: 12, color: _slate500),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // 7. Empty state
  // -------------------------------------------------------------------------

  Widget _buildEmptyState(Color accentColor) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: _slate200),
            const SizedBox(height: 16),
            Text(
              'No invoices or quotes yet',
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: _slate500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first invoice to get started.',
              style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: _slate400),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const InvoiceFormScreen(docType: 'invoice'),
                ));
              },
              icon: const Icon(Icons.add, size: 18),
              label: Text(
                'Create Invoice',
                style: TextStyle(fontFamily: 'Inter',
                    fontSize: 14, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // 8. Footer
  // -------------------------------------------------------------------------

  Widget _buildFooter(Color accentColor) {
    return Column(
      children: [
        Text(
          'Invoice by OpenHood',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: accentColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your data is stored locally',
          style: TextStyle(fontFamily: 'Inter',fontSize: 12, color: _slate400),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () {
            // Could launch URL in production
          },
          child: Text(
            'support@openhood.com',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 12,
              color: accentColor,
              decoration: TextDecoration.underline,
              decorationColor: accentColor,
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Utility
  // -------------------------------------------------------------------------

  static Uint8List _base64ToBytes(String base64Str) {
    try {
      final cleaned = base64Str.contains(',')
          ? base64Str.split(',').last
          : base64Str;
      return base64Decode(cleaned);
    } catch (_) {
      return Uint8List(0);
    }
  }
}

// Backup/Restore functionality moved to business_list_screen.dart
