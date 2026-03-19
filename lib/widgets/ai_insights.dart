import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


import '../providers/app_state.dart';
import '../models/models.dart';
import '../utils/helpers.dart';

// ─── Insight model ──────────────────────────────────────────────────────────

class Insight {
  final IconData icon;
  final String text;
  final String type; // 'warning', 'reminder', 'info', 'tip'

  const Insight({
    required this.icon,
    required this.text,
    required this.type,
  });
}

// ─── Insight generation ─────────────────────────────────────────────────────

double _invoiceGrand(Invoice inv) {
  var subtotal = 0.0;
  var itemTax = 0.0;

  for (final item in inv.lineItems) {
    final lineTotal = round2(item.quantity * item.unitPrice);
    subtotal = round2(subtotal + lineTotal);
    if (item.taxPercent > 0) {
      itemTax = round2(itemTax + round2(lineTotal * item.taxPercent / 100));
    }
  }

  double disc;
  if (inv.discountType == DiscountType.percent) {
    disc = round2(subtotal * inv.discountValue / 100);
  } else {
    disc = round2(inv.discountValue);
  }

  final taxable = round2(subtotal - disc);

  var sumTax = 0.0;
  for (final tax in inv.taxLines) {
    sumTax = round2(sumTax + round2(taxable * tax.rate / 100));
  }

  final totalTax = round2(itemTax + sumTax);
  return round2(taxable + totalTax + inv.shipping);
}

double _invoiceBalance(Invoice inv) {
  return round2(_invoiceGrand(inv) - inv.amountPaid);
}

String _currencySymbol(AppState state) {
  final biz = state.activeBusiness;
  return CURRENCIES[biz.currency]?.symbol ?? '\$';
}

String _fmtAmount(double amount, String symbol) {
  return '$symbol${amount.toStringAsFixed(2)}';
}

int _daysBetween(String dateStr1, String dateStr2) {
  try {
    final d1 = DateTime.parse(dateStr1);
    final d2 = DateTime.parse(dateStr2);
    return d2.difference(d1).inDays;
  } catch (_) {
    return 0;
  }
}

String _clientName(AppState state, Invoice inv) {
  if (inv.snapshotClient != null && inv.snapshotClient!.companyName.isNotEmpty) {
    return inv.snapshotClient!.companyName;
  }
  final client = state.getClient(inv.clientId);
  if (client != null && client.companyName.isNotEmpty) {
    return client.companyName;
  }
  return 'Unknown Client';
}

List<Insight> generateInsights(AppState state) {
  final insights = <Insight>[];
  final bizInv = state.activeInvoices;
  final bizQt = state.activeQuotes;
  final sym = _currencySymbol(state);
  final t = today();
  final now = DateTime.now();

  final paid = bizInv.where((i) => i.status == InvoiceStatus.paid).toList();
  final sent = bizInv.where((i) => i.status == InvoiceStatus.sent).toList();
  final draft = bizInv.where((i) => i.status == InvoiceStatus.draft).toList();
  final overdue = sent
      .where((i) => i.dueDate.isNotEmpty && i.dueDate.compareTo(t) < 0)
      .toList();

  // 1. Overdue invoices
  for (final inv in overdue) {
    final days = _daysBetween(inv.dueDate, t);
    final name = _clientName(state, inv);
    insights.add(Insight(
      icon: Icons.warning_amber_rounded,
      text:
          '${inv.invoiceNumber} ($name) is $days day${days == 1 ? '' : 's'} overdue. Consider sending a follow-up.',
      type: 'warning',
    ));
  }

  // 2. Due soon (within 7 days, not overdue)
  final dueSoon = sent.where((i) {
    if (i.dueDate.isEmpty) return false;
    final daysUntil = _daysBetween(t, i.dueDate);
    return daysUntil >= 0 && daysUntil <= 7;
  }).toList();

  for (final inv in dueSoon) {
    final days = _daysBetween(t, inv.dueDate);
    final name = _clientName(state, inv);
    final amount = _fmtAmount(_invoiceBalance(inv), sym);
    insights.add(Insight(
      icon: Icons.notifications_active_outlined,
      text:
          '${inv.invoiceNumber} ($name) is due in $days day${days == 1 ? '' : 's'}. Payment of $amount expected soon.',
      type: 'reminder',
    ));
  }

  // 3. Old drafts (>= 3 days)
  for (final inv in draft) {
    if (inv.invoiceDate.isEmpty) continue;
    final days = _daysBetween(inv.invoiceDate, t);
    if (days >= 3) {
      insights.add(Insight(
        icon: Icons.lightbulb_outline,
        text:
            '${inv.invoiceNumber} has been a draft for $days days. Ready to send it?',
        type: 'tip',
      ));
    }
  }

  // 4. Sent quotes > 5 days old
  final sentQuotes =
      bizQt.where((q) => q.status == InvoiceStatus.sent).toList();
  for (final q in sentQuotes) {
    if (q.invoiceDate.isEmpty) continue;
    final days = _daysBetween(q.invoiceDate, t);
    if (days > 5) {
      final name = _clientName(state, q);
      insights.add(Insight(
        icon: Icons.notifications_outlined,
        text:
            'Quote ${q.invoiceNumber} for $name sent $days days ago. Follow up?',
        type: 'info',
      ));
    }
  }

  // 5. Revenue trend: compare this month vs last month paid total
  final thisMonth = now.month;
  final thisYear = now.year;
  final lastMonth = thisMonth == 1 ? 12 : thisMonth - 1;
  final lastYear = thisMonth == 1 ? thisYear - 1 : thisYear;

  double thisMonthTotal = 0;
  double lastMonthTotal = 0;

  for (final inv in paid) {
    if (inv.invoiceDate.isEmpty) continue;
    try {
      final d = DateTime.parse(inv.invoiceDate);
      final grand = _invoiceGrand(inv);
      if (d.year == thisYear && d.month == thisMonth) {
        thisMonthTotal += grand;
      } else if (d.year == lastYear && d.month == lastMonth) {
        lastMonthTotal += grand;
      }
    } catch (_) {}
  }

  if (lastMonthTotal > 0) {
    final change =
        ((thisMonthTotal - lastMonthTotal) / lastMonthTotal * 100).round();
    if (change > 0) {
      insights.add(Insight(
        icon: Icons.trending_up_rounded,
        text: 'Revenue up $change% vs last month. Great work!',
        type: 'info',
      ));
    } else if (change < 0) {
      insights.add(Insight(
        icon: Icons.trending_down_rounded,
        text:
            'Revenue down ${change.abs()}% vs last month. Follow up on outstanding invoices.',
        type: 'tip',
      ));
    }
  }

  // 6. Total outstanding
  final outstandingInvoices =
      bizInv.where((i) => i.status == InvoiceStatus.sent).toList();
  if (outstandingInvoices.isNotEmpty) {
    double totalOutstanding = 0;
    for (final inv in outstandingInvoices) {
      totalOutstanding += _invoiceBalance(inv);
    }
    insights.add(Insight(
      icon: Icons.account_balance_wallet_outlined,
      text:
          '${_fmtAmount(totalOutstanding, sym)} outstanding across ${outstandingInvoices.length} invoice${outstandingInvoices.length == 1 ? '' : 's'}.',
      type: 'info',
    ));
  }

  // 7. No clients but has invoices
  if (state.activeClients.isEmpty && bizInv.isNotEmpty) {
    insights.add(Insight(
      icon: Icons.people_outline,
      text: 'Add clients to keep invoices organized.',
      type: 'tip',
    ));
  }

  // 8. If no insights at all
  if (insights.isEmpty) {
    insights.add(Insight(
      icon: Icons.check_circle_outline,
      text: 'All caught up! No pending actions right now.',
      type: 'info',
    ));
  }

  return insights;
}

// ─── Insight type styling ───────────────────────────────────────────────────

class _InsightStyle {
  final Color background;
  final Color border;
  final Color textColor;
  final Color iconColor;

  const _InsightStyle({
    required this.background,
    required this.border,
    required this.textColor,
    required this.iconColor,
  });
}

_InsightStyle _styleForType(String type) {
  switch (type) {
    case 'warning':
      return const _InsightStyle(
        background: Color(0xFFFEF2F2), // red-50
        border: Color(0xFFFEE2E2), // red-100
        textColor: Color(0xFFB91C1C), // red-700
        iconColor: Color(0xFFEF4444), // red-500
      );
    case 'reminder':
      return const _InsightStyle(
        background: Color(0xFFFFFBEB), // amber-50
        border: Color(0xFFFEF3C7), // amber-100
        textColor: Color(0xFFB45309), // amber-700
        iconColor: Color(0xFFF59E0B), // amber-500
      );
    case 'tip':
      return const _InsightStyle(
        background: Color(0xFFECFDF5), // emerald-50
        border: Color(0xFFD1FAE5), // emerald-100
        textColor: Color(0xFF047857), // emerald-700
        iconColor: Color(0xFF10B981), // emerald-500
      );
    case 'info':
    default:
      return const _InsightStyle(
        background: Color(0xFFEFF6FF), // blue-50
        border: Color(0xFFDBEAFE), // blue-100
        textColor: Color(0xFF1D4ED8), // blue-700
        iconColor: Color(0xFF3B82F6), // blue-500
      );
  }
}

// ─── AiInsightsFab ──────────────────────────────────────────────────────────

class AiInsightsFab extends StatelessWidget {
  const AiInsightsFab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final insights = generateInsights(state);
        final badgeCount = insights
            .where((i) => i.type == 'warning' || i.type == 'reminder')
            .length;

        final accentHex = state.activeBusiness.accentColor.isNotEmpty
            ? state.activeBusiness.accentColor
            : '#6366f1';
        final accentRgb = hexToRgb(accentHex);
        final accentColor =
            Color.fromARGB(255, accentRgb[0], accentRgb[1], accentRgb[2]);
        final darkerHex = mixColor(accentRgb, [0, 0, 0], 0.2);
        final darkerRgb = hexToRgb(darkerHex);
        final darkerColor =
            Color.fromARGB(255, darkerRgb[0], darkerRgb[1], darkerRgb[2]);

        return Positioned(
          bottom: 90,
          right: 16,
          child: GestureDetector(
            onTap: () => showAiInsightsModal(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [accentColor, darkerColor],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          badgeCount > 9 ? '9+' : '$badgeCount',
                          style: TextStyle(fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── AiInsightsModal ────────────────────────────────────────────────────────

void showAiInsightsModal(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _AiInsightsSheet(),
  );
}

class _AiInsightsSheet extends StatelessWidget {
  const _AiInsightsSheet();

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(
      builder: (context, state, _) {
        final insights = generateInsights(state);
        final badgeCount = insights
            .where((i) => i.type == 'warning' || i.type == 'reminder')
            .length;

        final accentHex = state.activeBusiness.accentColor.isNotEmpty
            ? state.activeBusiness.accentColor
            : '#6366f1';
        final accentRgb = hexToRgb(accentHex);
        final accentColor =
            Color.fromARGB(255, accentRgb[0], accentRgb[1], accentRgb[2]);
        final darkerHex = mixColor(accentRgb, [0, 0, 0], 0.2);
        final darkerRgb = hexToRgb(darkerHex);
        final darkerColor =
            Color.fromARGB(255, darkerRgb[0], darkerRgb[1], darkerRgb[2]);

        return DraggableScrollableSheet(
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  // Drag handle
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Header
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      children: [
                        // Gradient icon
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [accentColor, darkerColor],
                            ),
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Title + subtitle
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'AI Insights',
                                    style: TextStyle(fontFamily: 'Inter',
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF111827),
                                    ),
                                  ),
                                  if (badgeCount > 0) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEF4444),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$badgeCount',
                                        style: TextStyle(fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Smart analysis of your business data',
                                style: TextStyle(fontFamily: 'Inter',
                                  fontSize: 13,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Close button
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1),

                  // Insights list
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: insights.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final insight = insights[index];
                        return _InsightCard(insight: insight);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── InsightCard ────────────────────────────────────────────────────────────

class _InsightCard extends StatelessWidget {
  final Insight insight;

  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    final style = _styleForType(insight.type);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(insight.icon, color: style.iconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              insight.text,
              style: TextStyle(fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: style.textColor,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
