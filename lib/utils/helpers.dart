import 'dart:math' as math;
import 'dart:ui';

import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/models.dart';

// ---------------------------------------------------------------------------
// 1. UID
// ---------------------------------------------------------------------------
const _uuid = Uuid();

String uid() => _uuid.v4().substring(0, 8);

// ---------------------------------------------------------------------------
// 2. Today
// ---------------------------------------------------------------------------
String today() => DateFormat('yyyy-MM-dd').format(DateTime.now());

// ---------------------------------------------------------------------------
// 3. Add days
// ---------------------------------------------------------------------------
String addDays(String dateStr, int days) {
  final date = DateTime.parse(dateStr);
  final result = date.add(Duration(days: days));
  return DateFormat('yyyy-MM-dd').format(result);
}

// ---------------------------------------------------------------------------
// 4. Format date
// ---------------------------------------------------------------------------
String formatDate(String dateStr) {
  final date = DateTime.parse(dateStr);
  return DateFormat('MMM d, yyyy').format(date);
}

// ---------------------------------------------------------------------------
// 5. Round to 2 decimal places
// ---------------------------------------------------------------------------
double round2(double n) => double.parse(n.toStringAsFixed(2));

// ---------------------------------------------------------------------------
// 6. Number to words
// ---------------------------------------------------------------------------
String numberToWords(double num, String currencyCode) {
  const ones = [
    '',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];

  const tens = [
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];

  // Currency names: [major singular, minor unit name]
  const currencyNames = {
    'USD': ['Dollar', 'Cents'],
    'EUR': ['Euro', 'Cents'],
    'GBP': ['Pound', 'Pence'],
    'INR': ['Rupee', 'Paise'],
    'AUD': ['Dollar', 'Cents'],
    'CAD': ['Dollar', 'Cents'],
    'JPY': ['Yen', ''],
  };

  const scales = ['', 'Thousand', 'Million', 'Billion'];

  String chunk(int n) {
    if (n == 0) return '';
    if (n < 20) return ones[n];
    if (n < 100) {
      final remainder = n % 10;
      return '${tens[n ~/ 10]}${remainder > 0 ? ' ${ones[remainder]}' : ''}';
    }
    final remainder = n % 100;
    return '${ones[n ~/ 100]} Hundred${remainder > 0 ? ' ${chunk(remainder)}' : ''}';
  }

  if (num == 0) {
    final curr = currencyNames[currencyCode] ?? ['Dollar', 'Cents'];
    return 'Zero ${curr[0]}s';
  }

  final intPart = num.truncate().abs();
  final decPart = ((num.abs() - intPart) * 100).round();

  // Convert integer part to words
  final parts = <String>[];
  var remaining = intPart;
  var scaleIndex = 0;

  while (remaining > 0) {
    final current = remaining % 1000;
    if (current > 0) {
      final word = chunk(current);
      if (scales[scaleIndex].isNotEmpty) {
        parts.insert(0, '$word ${scales[scaleIndex]}');
      } else {
        parts.insert(0, word);
      }
    }
    remaining ~/= 1000;
    scaleIndex++;
  }

  final curr = currencyNames[currencyCode] ?? ['Dollar', 'Cents'];
  final majorUnit = intPart == 1 ? curr[0] : '${curr[0]}s';
  var result = '${parts.join(' ')} $majorUnit';

  if (decPart > 0 && curr[1].isNotEmpty) {
    result += ' and $decPart ${curr[1]}';
  }

  return result;
}

// ---------------------------------------------------------------------------
// 7. Color utilities
// ---------------------------------------------------------------------------
const String DEFAULT_ACCENT = '#6366f1';
const String defaultAccent = DEFAULT_ACCENT;

List<int> hexToRgb(String hex) {
  final h = hex.replaceAll('#', '');
  return [
    int.parse(h.substring(0, 2), radix: 16),
    int.parse(h.substring(2, 4), radix: 16),
    int.parse(h.substring(4, 6), radix: 16),
  ];
}

String rgbToHex(int r, int g, int b) {
  return '#${r.toRadixString(16).padLeft(2, '0')}'
      '${g.toRadixString(16).padLeft(2, '0')}'
      '${b.toRadixString(16).padLeft(2, '0')}';
}

String mixColor(List<int> rgb, List<int> target, double amount) {
  final r = (rgb[0] + (target[0] - rgb[0]) * amount).round().clamp(0, 255);
  final g = (rgb[1] + (target[1] - rgb[1]) * amount).round().clamp(0, 255);
  final b = (rgb[2] + (target[2] - rgb[2]) * amount).round().clamp(0, 255);
  return rgbToHex(r, g, b);
}

double luminance(int r, int g, int b) {
  final rs = r / 255.0;
  final gs = g / 255.0;
  final bs = b / 255.0;
  final rl = rs <= 0.03928 ? rs / 12.92 : math.pow((rs + 0.055) / 1.055, 2.4).toDouble();
  final gl = gs <= 0.03928 ? gs / 12.92 : math.pow((gs + 0.055) / 1.055, 2.4).toDouble();
  final bl = bs <= 0.03928 ? bs / 12.92 : math.pow((bs + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * rl + 0.7152 * gl + 0.0722 * bl;
}

Color contrastText(String hex) {
  final rgb = hexToRgb(hex);
  final lum = luminance(rgb[0], rgb[1], rgb[2]);
  return lum > 0.179
      ? const Color(0xFF1a1a1a) // dark text
      : const Color(0xFFFFFFFF); // white text
}

Map<String, String> buildAccentPalette(String hex) {
  final rgb = hexToRgb(hex);
  const white = [255, 255, 255];
  const black = [0, 0, 0];

  return {
    '50': mixColor(rgb, white, 0.95),
    '100': mixColor(rgb, white, 0.85),
    '200': mixColor(rgb, white, 0.7),
    '300': mixColor(rgb, white, 0.5),
    '400': mixColor(rgb, white, 0.25),
    '500': rgbToHex(rgb[0], rgb[1], rgb[2]),
    '600': mixColor(rgb, black, 0.15),
    '700': mixColor(rgb, black, 0.3),
    '800': mixColor(rgb, black, 0.45),
    '900': mixColor(rgb, black, 0.6),
    'text': contrastText(hex) == const Color(0xFFFFFFFF) ? '#ffffff' : '#1a1a1a',
    'text700': contrastText(mixColor(rgb, black, 0.3)) == const Color(0xFFFFFFFF)
        ? '#ffffff'
        : '#1a1a1a',
  };
}

// ---------------------------------------------------------------------------
// 8. Format address
// ---------------------------------------------------------------------------
String formatAddr(Address a) {
  final lines = <String>[];
  if (a.line1.isNotEmpty) lines.add(a.line1);
  final cityStateZip = <String>[];
  if (a.city.isNotEmpty) cityStateZip.add(a.city);
  if (a.state.isNotEmpty) cityStateZip.add(a.state);
  if (a.zip.isNotEmpty) cityStateZip.add(a.zip);
  if (cityStateZip.isNotEmpty) lines.add(cityStateZip.join(', '));
  if (a.country.isNotEmpty) lines.add(a.country);
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// 9. Invoice totals calculation
// ---------------------------------------------------------------------------
class InvoiceTotals {
  final double subtotal;
  final double disc;
  final double taxable;
  final double itemTax;
  final double sumTax;
  final double totalTax;
  final double grand;
  final double balance;
  final String Function(double) fmt;
  final String sym;

  const InvoiceTotals({
    required this.subtotal,
    required this.disc,
    required this.taxable,
    required this.itemTax,
    required this.sumTax,
    required this.totalTax,
    required this.grand,
    required this.balance,
    required this.fmt,
    required this.sym,
  });
}

InvoiceTotals calcTotals(Invoice inv) {
  final currencyCode = inv.currency;
  final sym = CURRENCIES[currencyCode]?.symbol ?? '\$';
  final formatter = NumberFormat.currency(
    symbol: sym,
    decimalDigits: 2,
  );
  String fmt(double v) => formatter.format(v);

  // Subtotal: sum of line items
  var subtotal = 0.0;
  var itemTax = 0.0;

  for (final item in inv.lineItems) {
    final qty = item.quantity;
    final rate = item.unitPrice;
    final lineTotal = round2(qty * rate);
    subtotal = round2(subtotal + lineTotal);

    // Per-item tax
    if (item.taxPercent > 0) {
      itemTax = round2(itemTax + round2(lineTotal * item.taxPercent / 100));
    }
  }

  // Discount
  double disc;
  if (inv.discountType == DiscountType.percent) {
    disc = round2(subtotal * inv.discountValue / 100);
  } else {
    disc = round2(inv.discountValue);
  }

  final taxable = round2(subtotal - disc);

  // Summary-level taxes
  var sumTax = 0.0;
  for (final tax in inv.taxLines) {
    sumTax = round2(sumTax + round2(taxable * tax.rate / 100));
  }

  final totalTax = round2(itemTax + sumTax);
  final grand = round2(taxable + totalTax);

  // Balance
  final paid = round2(inv.amountPaid);
  final balance = round2(grand - paid);

  return InvoiceTotals(
    subtotal: subtotal,
    disc: disc,
    taxable: taxable,
    itemTax: itemTax,
    sumTax: sumTax,
    totalTax: totalTax,
    grand: grand,
    balance: balance,
    fmt: fmt,
    sym: sym,
  );
}

// ---------------------------------------------------------------------------
// 10. CSV helpers
// ---------------------------------------------------------------------------
const String CSV_HEADER =
    'Company Name,Contact Person,Email,Phone,Street,City,State,Zip,Country';

String _escapeCsv(String value) {
  if (value.contains(',') || value.contains('"') || value.contains('\n')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

String clientToCsvRow(Client c) {
  return [
    _escapeCsv(c.companyName),
    _escapeCsv(c.contactPerson),
    _escapeCsv(c.email),
    _escapeCsv(c.phone),
    _escapeCsv(c.address.line1),
    _escapeCsv(c.address.city),
    _escapeCsv(c.address.state),
    _escapeCsv(c.address.zip),
    _escapeCsv(c.address.country),
  ].join(',');
}

List<Client> parseClientsCsv(String text, String businessId) {
  final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
  if (lines.isEmpty) return [];

  // Skip header if it matches
  final startIndex =
      lines[0].toLowerCase().contains('company name') ? 1 : 0;

  final clients = <Client>[];
  for (var i = startIndex; i < lines.length; i++) {
    final fields = _parseCsvLine(lines[i]);
    if (fields.isEmpty) continue;

    final get = (int idx) => idx < fields.length ? fields[idx].trim() : '';

    clients.add(Client(
      id: uid(),
      businessId: businessId,
      companyName: get(0),
      contactPerson: get(1),
      email: get(2),
      phone: get(3),
      address: Address(
        line1: get(4),
        line2: '',
        city: get(5),
        state: get(6),
        zip: get(7),
        country: get(8),
      ),
      taxId: '',
    ));
  }

  return clients;
}

List<String> _parseCsvLine(String line) {
  final fields = <String>[];
  var current = StringBuffer();
  var inQuotes = false;

  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        current.write(ch);
      }
    } else {
      if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        fields.add(current.toString());
        current = StringBuffer();
      } else {
        current.write(ch);
      }
    }
  }
  fields.add(current.toString());
  return fields;
}

String invoiceToCsvRow(Invoice inv, String clientName) {
  final totals = calcTotals(inv);
  return [
    _escapeCsv(inv.invoiceNumber),
    _escapeCsv(clientName),
    _escapeCsv(inv.invoiceDate),
    _escapeCsv(inv.dueDate),
    _escapeCsv(inv.status.label),
    _escapeCsv(totals.subtotal.toStringAsFixed(2)),
    _escapeCsv(totals.disc.toStringAsFixed(2)),
    _escapeCsv(totals.totalTax.toStringAsFixed(2)),
    _escapeCsv(totals.grand.toStringAsFixed(2)),
    _escapeCsv(totals.balance.toStringAsFixed(2)),
    _escapeCsv(inv.currency),
  ].join(',');
}

const String INVOICE_CSV_HEADER =
    'Invoice Number,Client,Date,Due Date,Status,Subtotal,Discount,Tax,Total,Balance,Currency';
