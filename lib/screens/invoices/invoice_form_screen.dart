import 'package:flutter/material.dart';
import 'package:provider/provider.dart';


import '../../providers/app_state.dart';
import '../../models/models.dart';
import '../../utils/helpers.dart';
import '../../widgets/shared_widgets.dart';
import 'invoice_detail_screen.dart';

// ─── Color constants ────────────────────────────────────────────────────────

const Color _slate50 = Color(0xFFF8FAFC);
const Color _slate100 = Color(0xFFF1F5F9);
const Color _slate200 = Color(0xFFE2E8F0);
const Color _slate400 = Color(0xFF94A3B8);
const Color _slate500 = Color(0xFF64748B);
const Color _slate600 = Color(0xFF475569);
const Color _slate700 = Color(0xFF334155);
const Color _slate800 = Color(0xFF1E293B);
const Color _slate900 = Color(0xFF0F172A);

// ─── InvoiceFormScreen ──────────────────────────────────────────────────────

class InvoiceFormScreen extends StatefulWidget {
  final String docType; // 'invoice' or 'quote'
  final String? editInvoiceId;

  const InvoiceFormScreen({
    super.key,
    required this.docType,
    this.editInvoiceId,
  });

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  bool get _isInvoice => widget.docType == 'invoice';
  bool get _isEditing => widget.editInvoiceId != null;

  // ── Form state fields
  late String _businessId;
  late String _clientId;
  late String _invoiceNumber;
  late String _invoiceDate;
  late String _dueDate;
  late String _poNumber;
  late String _currency;
  late InvoiceStatus _status;
  late List<LineItem> _lineItems;
  late DiscountType _discountType;
  late double _discountValue;
  late List<TaxLine> _taxLines;
  late double _shipping;
  late double _amountPaid;
  late String _paymentTerms;
  late String _notes;
  late String _termsConditions;
  late String _signatoryName;
  late String _signatoryDesignation;

  bool _initialized = false;
  bool _isDirty = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final appState = context.read<AppState>();

    if (_isEditing) {
      final inv = appState.getInvoice(widget.editInvoiceId!);
      if (inv != null) {
        _businessId = inv.businessId;
        _clientId = inv.clientId;
        _invoiceNumber = inv.invoiceNumber;
        _invoiceDate = inv.invoiceDate;
        _dueDate = inv.dueDate;
        _poNumber = inv.poNumber;
        _currency = inv.currency;
        _status = inv.status;
        _lineItems = List.from(inv.lineItems);
        _discountType = inv.discountType;
        _discountValue = inv.discountValue;
        _taxLines = List.from(inv.taxLines);
        _shipping = inv.shipping;
        _amountPaid = inv.amountPaid;
        _paymentTerms = inv.paymentTerms;
        _notes = inv.notes;
        _termsConditions = inv.termsConditions;
        _signatoryName = inv.signatoryName;
        _signatoryDesignation = inv.signatoryDesignation;
        return;
      }
    }

    // New document defaults
    final biz = appState.activeBusiness;
    _businessId = biz.id;
    _clientId = '';
    final nextNum = _isInvoice ? appState.nextInvoiceNum : appState.nextQuoteNum;
    final prefix = _isInvoice ? 'INV' : 'QUO';
    _invoiceNumber = '$prefix-${nextNum.toString().padLeft(4, '0')}';
    _invoiceDate = today();
    _dueDate = addDays(today(), 30);
    _poNumber = '';
    _currency = biz.currency;
    _status = InvoiceStatus.draft;
    _lineItems = [
      LineItem(
        id: uid(),
        description: '',
        hsnSac: '',
        quantity: 1,
        unit: 'pcs',
        unitPrice: 0,
        taxPercent: 0,
      ),
    ];
    _discountType = DiscountType.flat;
    _discountValue = 0;
    _taxLines = [];
    _shipping = 0;
    _amountPaid = 0;
    _paymentTerms = biz.paymentTerms;
    _notes = biz.notes;
    _termsConditions = biz.termsConditions;
    _signatoryName = biz.signatoryName;
    _signatoryDesignation = biz.signatoryDesignation;
  }

  Future<bool> _onWillPop() async {
    if (!_isDirty) return true;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Discard changes?',
            style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 17)),
        content: Text(
          'You have unsaved changes. Are you sure you want to leave?',
          style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: const Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Keep Editing',
                style: TextStyle(fontFamily: 'Inter', color: const Color(0xFF64748B))),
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
    final appState = context.watch<AppState>();
    final accent = Theme.of(context).primaryColor;

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: _slate800),
            onPressed: () async {
              if (_isDirty) {
                final shouldPop = await _onWillPop();
                if (shouldPop && context.mounted) Navigator.pop(context);
              } else {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(
            _isEditing
                ? 'Edit ${_isInvoice ? 'Invoice' : 'Quote'}'
                : 'New ${_isInvoice ? 'Invoice' : 'Quote'}',
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _slate900,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ═══════ 1. CLIENT (BILL TO) ═══════
              _sectionTitle('Client (Bill To)'),
              const SizedBox(height: 8),
              _buildClientDropdown(appState),

              const SizedBox(height: 24),

              // ═══════ 2. DATES & DETAILS ═══════
              _sectionTitle('Details'),
              const SizedBox(height: 8),
              _buildBusinessDropdown(appState),
              const SizedBox(height: 12),
              _buildDetailsSection(appState),

              const SizedBox(height: 24),

              // ═══════ 3. LINE ITEMS ═══════
              _sectionTitle('Line Items'),
              const SizedBox(height: 8),
              _buildLineItemsSection(),

              const SizedBox(height: 24),

              // ═══════ 4. TOTALS & TAX/DISCOUNT ═══════
              _sectionTitle('Totals & Adjustments'),
              const SizedBox(height: 8),
              _buildTotalsSection(),

              const SizedBox(height: 24),

              // ═══════ 5. NOTES & FOOTER ═══════
              _sectionTitle('Notes & Footer'),
              const SizedBox(height: 8),
              AppTextArea(
                label: 'Payment Terms',
                value: _paymentTerms,
                onChanged: (v) { setState(() => _paymentTerms = v); _markDirty(); },
                placeholder: 'e.g., Net 30',
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              AppTextArea(
                label: 'Notes',
                value: _notes,
                onChanged: (v) { setState(() => _notes = v); _markDirty(); },
                placeholder: 'Any additional notes...',
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              AppTextArea(
                label: 'Terms & Conditions',
                value: _termsConditions,
                onChanged: (v) { setState(() => _termsConditions = v); _markDirty(); },
                placeholder: 'Terms and conditions...',
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppInput(
                      label: 'Signatory Name',
                      value: _signatoryName,
                      onChanged: (v) { setState(() => _signatoryName = v); _markDirty(); },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppInput(
                      label: 'Designation',
                      value: _signatoryDesignation,
                      onChanged: (v) { setState(() => _signatoryDesignation = v); _markDirty(); },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // ═══════ SAVE BUTTON ═══════
              AccentButton(
                label: _isEditing ? 'Save Changes' : 'Save',
                icon: Icons.save_outlined,
                onPressed: () => _save(appState),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Section title ───────────────────────────────────────────────────────

  Widget _sectionTitle(String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: _slate400,
        letterSpacing: 1.4,
      ),
    );
  }

  // ─── Business dropdown ───────────────────────────────────────────────────

  Widget _buildBusinessDropdown(AppState appState) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _slate200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: appState.businesses.any((b) => b.id == _businessId)
              ? _businessId
              : null,
          hint: Text(
            'Select Business',
            style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: _slate400),
          ),
          items: appState.businesses.map((b) {
            return DropdownMenuItem(
              value: b.id,
              child: Text(
                b.name.isNotEmpty ? b.name : 'Unnamed Business',
                style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: _slate900),
              ),
            );
          }).toList(),
          onChanged: (id) {
            if (id == null) return;
            setState(() {
              _businessId = id;
              _clientId = ''; // reset client when business changes
              final biz = appState.getBusiness(id);
              if (biz != null) {
                _currency = biz.currency;
              }
            });
            _markDirty();
          },
        ),
      ),
    );
  }

  // ─── Client dropdown ─────────────────────────────────────────────────────

  Widget _buildClientDropdown(AppState appState) {
    final clients =
        appState.clients.where((c) => c.businessId == _businessId).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _slate200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value:
              clients.any((c) => c.id == _clientId) ? _clientId : null,
          hint: Text(
            'Select Client',
            style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: _slate400),
          ),
          items: clients.map((c) {
            return DropdownMenuItem(
              value: c.id,
              child: Text(
                c.companyName.isNotEmpty ? c.companyName : 'Unnamed Client',
                style: TextStyle(fontFamily: 'Inter',fontSize: 14, color: _slate900),
              ),
            );
          }).toList(),
          onChanged: (id) {
            if (id == null) return;
            setState(() => _clientId = id);
            _markDirty();
          },
        ),
      ),
    );
  }

  // ─── Details section ─────────────────────────────────────────────────────

  Widget _buildDetailsSection(AppState appState) {
    return Column(
      children: [
        // Invoice/Quote number
        AppInput(
          label: '${_isInvoice ? 'Invoice' : 'Quote'} Number',
          value: _invoiceNumber,
          onChanged: (v) { setState(() => _invoiceNumber = v); _markDirty(); },
          icon: Icons.tag,
        ),
        const SizedBox(height: 12),
        // Date pickers
        Row(
          children: [
            Expanded(
              child: _datePicker('Date', _invoiceDate, (d) {
                setState(() => _invoiceDate = d); _markDirty();
              }),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _datePicker('Due Date', _dueDate, (d) {
                setState(() => _dueDate = d); _markDirty();
              }),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Net presets
        Wrap(
          spacing: 8,
          children: [15, 30, 60].map((days) {
            return ActionChip(
              label: Text(
                'Net $days',
                style: TextStyle(fontFamily: 'Inter',fontSize: 11),
              ),
              onPressed: () {
                setState(() {
                  _dueDate = addDays(
                    _invoiceDate.isNotEmpty ? _invoiceDate : today(),
                    days,
                  );
                });
                _markDirty();
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        // PO Number
        AppInput(
          label: 'PO Number',
          value: _poNumber,
          onChanged: (v) { setState(() => _poNumber = v); _markDirty(); },
          placeholder: 'Optional',
        ),
        const SizedBox(height: 12),
        // Currency dropdown
        Row(
          children: [
            Expanded(child: _buildCurrencyDropdown()),
            const SizedBox(width: 12),
            // Read-only status
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STATUS',
                    style: TextStyle(fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _slate500,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  StatusPill(status: _status.label),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _datePicker(
      String label, String currentValue, ValueChanged<String> onPicked) {
    return GestureDetector(
      onTap: () async {
        final initial = currentValue.isNotEmpty
            ? DateTime.tryParse(currentValue) ?? DateTime.now()
            : DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: initial,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        if (picked != null) {
          final formatted =
              '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
          onPicked(formatted);
        }
      },
      child: AbsorbPointer(
        child: AppInput(
          label: label,
          value: currentValue.isNotEmpty ? formatDate(currentValue) : '',
          onChanged: (_) {},
          icon: Icons.calendar_today_outlined,
          placeholder: 'Select date',
        ),
      ),
    );
  }

  Widget _buildCurrencyDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CURRENCY',
          style: TextStyle(fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _slate500,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: _slate50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _slate200),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: CURRENCIES.containsKey(_currency) ? _currency : 'USD',
              items: CURRENCIES.entries.map((e) {
                return DropdownMenuItem(
                  value: e.key,
                  child: Text(
                    '${e.key} (${e.value.symbol})',
                    style: TextStyle(fontFamily: 'Inter',fontSize: 13, color: _slate900),
                  ),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) { setState(() => _currency = v); _markDirty(); }
              },
            ),
          ),
        ),
      ],
    );
  }

  // ─── Line items section ──────────────────────────────────────────────────

  Widget _buildLineItemsSection() {
    return Column(
      children: [
        ...List.generate(_lineItems.length, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LineItemCard(
              index: i,
              item: _lineItems[i],
              total: _lineItems.length,
              onChanged: (updated) {
                setState(() => _lineItems[i] = updated);
                _markDirty();
              },
              onMoveUp: i > 0
                  ? () {
                      setState(() {
                        final tmp = _lineItems[i];
                        _lineItems[i] = _lineItems[i - 1];
                        _lineItems[i - 1] = tmp;
                      });
                    }
                  : null,
              onMoveDown: i < _lineItems.length - 1
                  ? () {
                      setState(() {
                        final tmp = _lineItems[i];
                        _lineItems[i] = _lineItems[i + 1];
                        _lineItems[i + 1] = tmp;
                      });
                    }
                  : null,
              onDuplicate: () {
                setState(() {
                  _lineItems.insert(
                    i + 1,
                    _lineItems[i].copyWith(id: uid()),
                  );
                });
              },
              onDelete: _lineItems.length > 1
                  ? () {
                      setState(() => _lineItems.removeAt(i));
                    }
                  : null,
            ),
          );
        }),
        // Add Item button
        GestureDetector(
          onTap: () {
            setState(() {
              _lineItems.add(LineItem(
                id: uid(),
                description: '',
                hsnSac: '',
                quantity: 1,
                unit: 'pcs',
                unitPrice: 0,
                taxPercent: 0,
              ));
            });
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _slate400,
                style: BorderStyle.solid,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add, size: 18, color: _slate500),
                const SizedBox(width: 8),
                Text(
                  'Add Item',
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _slate600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Totals section ──────────────────────────────────────────────────────

  Widget _buildTotalsSection() {
    // Compute live totals
    var subtotal = 0.0;
    var itemTax = 0.0;
    for (final item in _lineItems) {
      final lineTotal = round2(item.quantity * item.unitPrice);
      subtotal = round2(subtotal + lineTotal);
      if (item.taxPercent > 0) {
        itemTax = round2(itemTax + round2(lineTotal * item.taxPercent / 100));
      }
    }

    double disc;
    if (_discountType == DiscountType.percent) {
      disc = round2(subtotal * _discountValue / 100);
    } else {
      disc = round2(_discountValue);
    }
    final taxable = round2(subtotal - disc);

    var sumTax = 0.0;
    for (final t in _taxLines) {
      sumTax = round2(sumTax + round2(taxable * t.rate / 100));
    }

    final totalTax = round2(itemTax + sumTax);
    final grand = round2(taxable + totalTax + _shipping);
    final balance = round2(grand - _amountPaid);

    final currencyInfo = CURRENCIES[_currency];
    final sym = currencyInfo?.symbol ?? '\$';

    return AppCard(
      child: Column(
        children: [
          // Discount row
          Row(
            children: [
              Expanded(
                flex: 2,
                child: AppInput(
                  label: 'Discount',
                  value: _discountValue > 0
                      ? _discountValue.toString()
                      : '',
                  onChanged: (v) {
                    setState(() {
                      _discountValue = double.tryParse(v) ?? 0;
                    });
                    _markDirty();
                  },
                  keyboardType: TextInputType.number,
                  placeholder: '0',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TYPE',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _slate500,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ToggleButtons(
                      isSelected: [
                        _discountType == DiscountType.flat,
                        _discountType == DiscountType.percent,
                      ],
                      onPressed: (index) {
                        setState(() {
                          _discountType = index == 0
                              ? DiscountType.flat
                              : DiscountType.percent;
                        });
                        _markDirty();
                      },
                      borderRadius: BorderRadius.circular(8),
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 36,
                      ),
                      children: [
                        Text(sym, style: TextStyle(fontFamily: 'Inter',fontSize: 13)),
                        Text('%', style: TextStyle(fontFamily: 'Inter',fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Tax lines
          _sectionTitle('Additional Taxes'),
          const SizedBox(height: 8),
          ...List.generate(_taxLines.length, (i) {
            final t = _taxLines[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: AppInput(
                      label: 'Tax Name',
                      value: t.name,
                      onChanged: (v) {
                        setState(() {
                          _taxLines[i] = t.copyWith(name: v);
                        });
                        _markDirty();
                      },
                      placeholder: 'e.g., GST',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppInput(
                      label: 'Rate %',
                      value: t.rate > 0 ? t.rate.toString() : '',
                      onChanged: (v) {
                        setState(() {
                          _taxLines[i] =
                              t.copyWith(rate: double.tryParse(v) ?? 0);
                        });
                        _markDirty();
                      },
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline,
                        color: Color(0xFFDC2626), size: 20),
                    onPressed: () {
                      setState(() => _taxLines.removeAt(i));
                    },
                  ),
                ],
              ),
            );
          }),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _taxLines.add(TaxLine(id: uid(), name: '', rate: 0));
              });
            },
            icon: const Icon(Icons.add, size: 16),
            label: Text(
              'Add Tax',
              style: TextStyle(fontFamily: 'Inter',fontSize: 12),
            ),
          ),

          const SizedBox(height: 12),

          // Shipping
          AppInput(
            label: 'Shipping',
            value: _shipping > 0 ? _shipping.toString() : '',
            onChanged: (v) {
              setState(() => _shipping = double.tryParse(v) ?? 0);
              _markDirty();
            },
            keyboardType: TextInputType.number,
            placeholder: '0',
          ),

          const SizedBox(height: 12),

          // Amount paid
          AppInput(
            label: 'Amount Paid',
            value: _amountPaid > 0 ? _amountPaid.toString() : '',
            onChanged: (v) {
              setState(() => _amountPaid = double.tryParse(v) ?? 0);
              _markDirty();
            },
            keyboardType: TextInputType.number,
            placeholder: '0',
          ),

          const SizedBox(height: 16),
          Divider(color: _slate200),
          const SizedBox(height: 8),

          // Computed totals display
          _totalRow('Subtotal', '$sym${subtotal.toStringAsFixed(2)}'),
          if (disc > 0)
            _totalRow('Discount', '- $sym${disc.toStringAsFixed(2)}'),
          _totalRow('Taxable', '$sym${taxable.toStringAsFixed(2)}'),
          if (totalTax > 0)
            _totalRow('Tax', '$sym${totalTax.toStringAsFixed(2)}'),
          if (_shipping > 0)
            _totalRow('Shipping', '$sym${_shipping.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'GRAND TOTAL',
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _slate900,
                ),
              ),
              Text(
                '$sym${grand.toStringAsFixed(2)}',
                style: TextStyle(fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          if (_amountPaid > 0) ...[
            const SizedBox(height: 4),
            _totalRow(
              'Balance Due',
              '$sym${balance.toStringAsFixed(2)}',
              color: const Color(0xFFDC2626),
            ),
          ],
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 12,
              color: color ?? _slate500,
            ),
          ),
          Text(
            value,
            style: TextStyle(fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color ?? _slate800,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Save ────────────────────────────────────────────────────────────────

  void _save(AppState appState) {
    if (_invoiceNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an invoice number.')),
      );
      return;
    }

    // Build snapshot data
    final biz = appState.getBusiness(_businessId);
    final cli = appState.getClient(_clientId);

    SnapshotBusiness? snapBiz;
    if (biz != null) {
      snapBiz = SnapshotBusiness(
        name: biz.name,
        logo: biz.logo,
        address: biz.address,
        phone: biz.phone,
        email: biz.email,
        website: biz.website,
        taxId: biz.taxId,
        accentColor: biz.accentColor,
      );
    }

    SnapshotClient? snapCli;
    if (cli != null) {
      snapCli = SnapshotClient(
        companyName: cli.companyName,
        contactPerson: cli.contactPerson,
        address: cli.address,
        phone: cli.phone,
        email: cli.email,
        taxId: cli.taxId,
      );
    }

    final inv = Invoice(
      id: _isEditing ? widget.editInvoiceId! : uid(),
      type: _isInvoice ? InvoiceType.invoice : InvoiceType.quote,
      businessId: _businessId,
      invoiceNumber: _invoiceNumber,
      invoiceDate: _invoiceDate,
      dueDate: _dueDate,
      poNumber: _poNumber,
      currency: _currency,
      status: _status,
      clientId: _clientId,
      snapshotBusiness: snapBiz,
      snapshotClient: snapCli,
      lineItems: _lineItems,
      discountType: _discountType,
      discountValue: _discountValue,
      taxLines: _taxLines,
      shipping: _shipping,
      amountPaid: _amountPaid,
      paymentTerms: _paymentTerms,
      notes: _notes,
      termsConditions: _termsConditions,
      signatoryName: _signatoryName,
      signatoryDesignation: _signatoryDesignation,
    );

    if (_isEditing) {
      appState.updateInvoice(inv.id, inv);
    } else {
      // addInvoice bumps the counter atomically
      appState.addInvoice(inv);
    }

    // Clear dirty flag so PopScope doesn't block
    _isDirty = false;

    if (context.mounted) {
      // Navigate to detail screen (replace form in nav stack)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => InvoiceDetailScreen(
            invoiceId: inv.id,
            docType: widget.docType,
          ),
        ),
      );
    }
  }
}

// ─── Line item card widget ─────────────────────────────────────────────────

class _LineItemCard extends StatelessWidget {
  final int index;
  final LineItem item;
  final int total;
  final ValueChanged<LineItem> onChanged;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onDuplicate;
  final VoidCallback? onDelete;

  const _LineItemCard({
    required this.index,
    required this.item,
    required this.total,
    required this.onChanged,
    this.onMoveUp,
    this.onMoveDown,
    required this.onDuplicate,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final lineTotal = round2(item.quantity * item.unitPrice);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _slate200),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: item number + action buttons
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _slate100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Item ${index + 1}',
                  style: TextStyle(fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _slate600,
                  ),
                ),
              ),
              const Spacer(),
              if (onMoveUp != null)
                _iconBtn(Icons.arrow_upward, onMoveUp!),
              if (onMoveDown != null)
                _iconBtn(Icons.arrow_downward, onMoveDown!),
              _iconBtn(Icons.copy_outlined, onDuplicate),
              if (onDelete != null)
                _iconBtn(Icons.delete_outline, onDelete!,
                    color: const Color(0xFFDC2626)),
            ],
          ),
          const SizedBox(height: 10),

          // Description
          AppTextArea(
            label: 'Description',
            value: item.description,
            onChanged: (v) => onChanged(item.copyWith(description: v)),
            placeholder: 'Item description',
            maxLines: 2,
          ),
          const SizedBox(height: 10),

          // HSN/SAC + Qty + Unit
          Row(
            children: [
              Expanded(
                child: AppInput(
                  label: 'HSN/SAC',
                  value: item.hsnSac,
                  onChanged: (v) => onChanged(item.copyWith(hsnSac: v)),
                  placeholder: 'Code',
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 60,
                child: AppInput(
                  label: 'Qty',
                  value: item.quantity > 0 ? item.quantity.toString() : '',
                  onChanged: (v) => onChanged(
                    item.copyWith(quantity: double.tryParse(v) ?? 0),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 70,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'UNIT',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _slate500,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: _slate50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _slate200),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: UNIT_OPTIONS.contains(item.unit)
                              ? item.unit
                              : 'pcs',
                          items: UNIT_OPTIONS.map((u) {
                            return DropdownMenuItem(
                              value: u,
                              child: Text(
                                u,
                                style: TextStyle(fontFamily: 'Inter',fontSize: 12),
                              ),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              onChanged(item.copyWith(unit: v));
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Price + Tax% + Total
          Row(
            children: [
              Expanded(
                child: AppInput(
                  label: 'Price',
                  value:
                      item.unitPrice > 0 ? item.unitPrice.toString() : '',
                  onChanged: (v) => onChanged(
                    item.copyWith(unitPrice: double.tryParse(v) ?? 0),
                  ),
                  keyboardType: TextInputType.number,
                  placeholder: '0.00',
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 60,
                child: AppInput(
                  label: 'Tax %',
                  value: item.taxPercent > 0
                      ? item.taxPercent.toString()
                      : '',
                  onChanged: (v) => onChanged(
                    item.copyWith(taxPercent: double.tryParse(v) ?? 0),
                  ),
                  keyboardType: TextInputType.number,
                  placeholder: '0',
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 80,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'TOTAL',
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _slate500,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lineTotal.toStringAsFixed(2),
                      style: TextStyle(fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _slate900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onPressed, {Color? color}) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 16, color: color ?? _slate500),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
      ),
    );
  }
}
