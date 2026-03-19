import 'dart:convert';

// ─── Currency ───────────────────────────────────────────────────────────────

class CurrencyInfo {
  final String symbol;
  final String name;

  const CurrencyInfo({required this.symbol, required this.name});
}

const Map<String, CurrencyInfo> CURRENCIES = {
  'USD': CurrencyInfo(symbol: '\$', name: 'US Dollar'),
  'EUR': CurrencyInfo(symbol: '€', name: 'Euro'),
  'GBP': CurrencyInfo(symbol: '£', name: 'British Pound'),
  'INR': CurrencyInfo(symbol: '₹', name: 'Indian Rupee'),
  'AUD': CurrencyInfo(symbol: 'A\$', name: 'Australian Dollar'),
  'CAD': CurrencyInfo(symbol: 'C\$', name: 'Canadian Dollar'),
  'JPY': CurrencyInfo(symbol: '¥', name: 'Japanese Yen'),
};

// ─── Unit Options ───────────────────────────────────────────────────────────

const List<String> UNIT_OPTIONS = [
  'hrs',
  'pcs',
  'units',
  'days',
  'months',
  'lots',
];

// ─── Address ────────────────────────────────────────────────────────────────

class Address {
  final String line1;
  final String line2;
  final String city;
  final String state;
  final String zip;
  final String country;

  const Address({
    required this.line1,
    required this.line2,
    required this.city,
    required this.state,
    required this.zip,
    required this.country,
  });

  factory Address.empty() => const Address(
        line1: '',
        line2: '',
        city: '',
        state: '',
        zip: '',
        country: '',
      );

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        line1: json['line1'] as String? ?? '',
        line2: json['line2'] as String? ?? '',
        city: json['city'] as String? ?? '',
        state: json['state'] as String? ?? '',
        zip: json['zip'] as String? ?? '',
        country: json['country'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'line1': line1,
        'line2': line2,
        'city': city,
        'state': state,
        'zip': zip,
        'country': country,
      };

  String formatted() {
    final parts = <String>[
      if (line1.isNotEmpty) line1,
      if (line2.isNotEmpty) line2,
      if (city.isNotEmpty || state.isNotEmpty || zip.isNotEmpty)
        [
          if (city.isNotEmpty) city,
          if (state.isNotEmpty) state,
          if (zip.isNotEmpty) zip,
        ].join(', '),
      if (country.isNotEmpty) country,
    ];
    return parts.join('\n');
  }

  Address copyWith({
    String? line1,
    String? line2,
    String? city,
    String? state,
    String? zip,
    String? country,
  }) =>
      Address(
        line1: line1 ?? this.line1,
        line2: line2 ?? this.line2,
        city: city ?? this.city,
        state: state ?? this.state,
        zip: zip ?? this.zip,
        country: country ?? this.country,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Address &&
          runtimeType == other.runtimeType &&
          line1 == other.line1 &&
          line2 == other.line2 &&
          city == other.city &&
          state == other.state &&
          zip == other.zip &&
          country == other.country;

  @override
  int get hashCode => Object.hash(line1, line2, city, state, zip, country);

  @override
  String toString() => 'Address(line1: $line1, city: $city, country: $country)';
}

// ─── BusinessProfile ────────────────────────────────────────────────────────

class BusinessProfile {
  final String id;
  final String name;
  final String logo;
  final Address address;
  final String phone;
  final String email;
  final String website;
  final String taxId;
  final String paymentTerms;
  final String notes;
  final String termsConditions;
  final String signatoryName;
  final String signatoryDesignation;
  final String currency;
  final String accentColor;

  const BusinessProfile({
    required this.id,
    required this.name,
    required this.logo,
    required this.address,
    required this.phone,
    required this.email,
    required this.website,
    required this.taxId,
    required this.paymentTerms,
    required this.notes,
    required this.termsConditions,
    required this.signatoryName,
    required this.signatoryDesignation,
    required this.currency,
    required this.accentColor,
  });

  factory BusinessProfile.fromJson(Map<String, dynamic> json) =>
      BusinessProfile(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        logo: json['logo'] as String? ?? '',
        address: json['address'] != null
            ? Address.fromJson(json['address'] as Map<String, dynamic>)
            : Address.empty(),
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        website: json['website'] as String? ?? '',
        taxId: json['taxId'] as String? ?? '',
        paymentTerms: json['paymentTerms'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
        termsConditions: json['termsConditions'] as String? ?? '',
        signatoryName: json['signatoryName'] as String? ?? '',
        signatoryDesignation: json['signatoryDesignation'] as String? ?? '',
        currency: json['currency'] as String? ?? 'USD',
        accentColor: json['accentColor'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'logo': logo,
        'address': address.toJson(),
        'phone': phone,
        'email': email,
        'website': website,
        'taxId': taxId,
        'paymentTerms': paymentTerms,
        'notes': notes,
        'termsConditions': termsConditions,
        'signatoryName': signatoryName,
        'signatoryDesignation': signatoryDesignation,
        'currency': currency,
        'accentColor': accentColor,
      };

  BusinessProfile copyWith({
    String? id,
    String? name,
    String? logo,
    Address? address,
    String? phone,
    String? email,
    String? website,
    String? taxId,
    String? paymentTerms,
    String? notes,
    String? termsConditions,
    String? signatoryName,
    String? signatoryDesignation,
    String? currency,
    String? accentColor,
  }) =>
      BusinessProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        logo: logo ?? this.logo,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        website: website ?? this.website,
        taxId: taxId ?? this.taxId,
        paymentTerms: paymentTerms ?? this.paymentTerms,
        notes: notes ?? this.notes,
        termsConditions: termsConditions ?? this.termsConditions,
        signatoryName: signatoryName ?? this.signatoryName,
        signatoryDesignation: signatoryDesignation ?? this.signatoryDesignation,
        currency: currency ?? this.currency,
        accentColor: accentColor ?? this.accentColor,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BusinessProfile &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'BusinessProfile(id: $id, name: $name)';
}

// ─── Client ─────────────────────────────────────────────────────────────────

class Client {
  final String id;
  final String businessId;
  final String companyName;
  final String contactPerson;
  final Address address;
  final String phone;
  final String email;
  final String taxId;

  const Client({
    required this.id,
    required this.businessId,
    required this.companyName,
    required this.contactPerson,
    required this.address,
    required this.phone,
    required this.email,
    required this.taxId,
  });

  factory Client.fromJson(Map<String, dynamic> json) => Client(
        id: json['id'] as String? ?? '',
        businessId: json['businessId'] as String? ?? '',
        companyName: json['companyName'] as String? ?? '',
        contactPerson: json['contactPerson'] as String? ?? '',
        address: json['address'] != null
            ? Address.fromJson(json['address'] as Map<String, dynamic>)
            : Address.empty(),
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        taxId: json['taxId'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'businessId': businessId,
        'companyName': companyName,
        'contactPerson': contactPerson,
        'address': address.toJson(),
        'phone': phone,
        'email': email,
        'taxId': taxId,
      };

  Client copyWith({
    String? id,
    String? businessId,
    String? companyName,
    String? contactPerson,
    Address? address,
    String? phone,
    String? email,
    String? taxId,
  }) =>
      Client(
        id: id ?? this.id,
        businessId: businessId ?? this.businessId,
        companyName: companyName ?? this.companyName,
        contactPerson: contactPerson ?? this.contactPerson,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        taxId: taxId ?? this.taxId,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Client && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Client(id: $id, companyName: $companyName)';
}

// ─── LineItem ───────────────────────────────────────────────────────────────

class LineItem {
  final String id;
  final String description;
  final String hsnSac;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double taxPercent;

  const LineItem({
    required this.id,
    required this.description,
    required this.hsnSac,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.taxPercent,
  });

  factory LineItem.fromJson(Map<String, dynamic> json) => LineItem(
        id: json['id'] as String? ?? '',
        description: json['description'] as String? ?? '',
        hsnSac: json['hsnSac'] as String? ?? '',
        quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
        unit: json['unit'] as String? ?? '',
        unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
        taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 0.0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'description': description,
        'hsnSac': hsnSac,
        'quantity': quantity,
        'unit': unit,
        'unitPrice': unitPrice,
        'taxPercent': taxPercent,
      };

  LineItem copyWith({
    String? id,
    String? description,
    String? hsnSac,
    double? quantity,
    String? unit,
    double? unitPrice,
    double? taxPercent,
  }) =>
      LineItem(
        id: id ?? this.id,
        description: description ?? this.description,
        hsnSac: hsnSac ?? this.hsnSac,
        quantity: quantity ?? this.quantity,
        unit: unit ?? this.unit,
        unitPrice: unitPrice ?? this.unitPrice,
        taxPercent: taxPercent ?? this.taxPercent,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LineItem &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'LineItem(id: $id, description: $description, qty: $quantity)';
}

// ─── TaxLine ────────────────────────────────────────────────────────────────

class TaxLine {
  final String id;
  final String name;
  final double rate;

  const TaxLine({
    required this.id,
    required this.name,
    required this.rate,
  });

  factory TaxLine.fromJson(Map<String, dynamic> json) => TaxLine(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        rate: (json['rate'] as num?)?.toDouble() ?? 0.0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rate': rate,
      };

  TaxLine copyWith({
    String? id,
    String? name,
    double? rate,
  }) =>
      TaxLine(
        id: id ?? this.id,
        name: name ?? this.name,
        rate: rate ?? this.rate,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaxLine && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TaxLine(id: $id, name: $name, rate: $rate)';
}

// ─── SnapshotBusiness ───────────────────────────────────────────────────────

class SnapshotBusiness {
  final String name;
  final String logo;
  final Address address;
  final String phone;
  final String email;
  final String website;
  final String taxId;
  final String accentColor;

  const SnapshotBusiness({
    required this.name,
    required this.logo,
    required this.address,
    required this.phone,
    required this.email,
    required this.website,
    required this.taxId,
    required this.accentColor,
  });

  factory SnapshotBusiness.fromJson(Map<String, dynamic> json) =>
      SnapshotBusiness(
        name: json['name'] as String? ?? '',
        logo: json['logo'] as String? ?? '',
        address: json['address'] != null
            ? Address.fromJson(json['address'] as Map<String, dynamic>)
            : Address.empty(),
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        website: json['website'] as String? ?? '',
        taxId: json['taxId'] as String? ?? '',
        accentColor: json['accentColor'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'logo': logo,
        'address': address.toJson(),
        'phone': phone,
        'email': email,
        'website': website,
        'taxId': taxId,
        'accentColor': accentColor,
      };

  SnapshotBusiness copyWith({
    String? name,
    String? logo,
    Address? address,
    String? phone,
    String? email,
    String? website,
    String? taxId,
    String? accentColor,
  }) =>
      SnapshotBusiness(
        name: name ?? this.name,
        logo: logo ?? this.logo,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        website: website ?? this.website,
        taxId: taxId ?? this.taxId,
        accentColor: accentColor ?? this.accentColor,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SnapshotBusiness &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          taxId == other.taxId;

  @override
  int get hashCode => Object.hash(name, taxId);

  @override
  String toString() => 'SnapshotBusiness(name: $name)';
}

// ─── SnapshotClient ─────────────────────────────────────────────────────────

class SnapshotClient {
  final String companyName;
  final String contactPerson;
  final Address address;
  final String phone;
  final String email;
  final String taxId;

  const SnapshotClient({
    required this.companyName,
    required this.contactPerson,
    required this.address,
    required this.phone,
    required this.email,
    required this.taxId,
  });

  factory SnapshotClient.fromJson(Map<String, dynamic> json) => SnapshotClient(
        companyName: json['companyName'] as String? ?? '',
        contactPerson: json['contactPerson'] as String? ?? '',
        address: json['address'] != null
            ? Address.fromJson(json['address'] as Map<String, dynamic>)
            : Address.empty(),
        phone: json['phone'] as String? ?? '',
        email: json['email'] as String? ?? '',
        taxId: json['taxId'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'contactPerson': contactPerson,
        'address': address.toJson(),
        'phone': phone,
        'email': email,
        'taxId': taxId,
      };

  SnapshotClient copyWith({
    String? companyName,
    String? contactPerson,
    Address? address,
    String? phone,
    String? email,
    String? taxId,
  }) =>
      SnapshotClient(
        companyName: companyName ?? this.companyName,
        contactPerson: contactPerson ?? this.contactPerson,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        taxId: taxId ?? this.taxId,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SnapshotClient &&
          runtimeType == other.runtimeType &&
          companyName == other.companyName &&
          taxId == other.taxId;

  @override
  int get hashCode => Object.hash(companyName, taxId);

  @override
  String toString() => 'SnapshotClient(companyName: $companyName)';
}

// ─── Enums ──────────────────────────────────────────────────────────────────

enum InvoiceType {
  invoice,
  quote;

  String toJson() => name;

  static InvoiceType fromJson(String value) {
    switch (value) {
      case 'invoice':
        return InvoiceType.invoice;
      case 'quote':
        return InvoiceType.quote;
      default:
        return InvoiceType.invoice;
    }
  }
}

enum InvoiceStatus {
  draft,
  sent,
  paid,
  accepted,
  declined;

  String get label {
    switch (this) {
      case InvoiceStatus.draft:
        return 'Draft';
      case InvoiceStatus.sent:
        return 'Sent';
      case InvoiceStatus.paid:
        return 'Paid';
      case InvoiceStatus.accepted:
        return 'Accepted';
      case InvoiceStatus.declined:
        return 'Declined';
    }
  }

  String toJson() => label;

  static InvoiceStatus fromJson(String value) {
    switch (value) {
      case 'Draft':
        return InvoiceStatus.draft;
      case 'Sent':
        return InvoiceStatus.sent;
      case 'Paid':
        return InvoiceStatus.paid;
      case 'Accepted':
        return InvoiceStatus.accepted;
      case 'Declined':
        return InvoiceStatus.declined;
      default:
        return InvoiceStatus.draft;
    }
  }
}

enum DiscountType {
  flat,
  percent;

  String toJson() => name;

  static DiscountType fromJson(String value) {
    switch (value) {
      case 'flat':
        return DiscountType.flat;
      case 'percent':
        return DiscountType.percent;
      default:
        return DiscountType.flat;
    }
  }
}

// ─── Invoice ────────────────────────────────────────────────────────────────

class Invoice {
  final String id;
  final InvoiceType type;
  final String businessId;
  final String invoiceNumber;
  final String invoiceDate;
  final String dueDate;
  final String poNumber;
  final String currency;
  final InvoiceStatus status;
  final String clientId;
  final SnapshotBusiness? snapshotBusiness;
  final SnapshotClient? snapshotClient;
  final String? convertedFromQuote;
  final List<LineItem> lineItems;
  final DiscountType discountType;
  final double discountValue;
  final List<TaxLine> taxLines;
  final double shipping;
  final double amountPaid;
  final String paymentTerms;
  final String notes;
  final String termsConditions;
  final String signatoryName;
  final String signatoryDesignation;

  const Invoice({
    required this.id,
    required this.type,
    required this.businessId,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.dueDate,
    required this.poNumber,
    required this.currency,
    required this.status,
    required this.clientId,
    this.snapshotBusiness,
    this.snapshotClient,
    this.convertedFromQuote,
    required this.lineItems,
    required this.discountType,
    required this.discountValue,
    required this.taxLines,
    required this.shipping,
    required this.amountPaid,
    required this.paymentTerms,
    required this.notes,
    required this.termsConditions,
    required this.signatoryName,
    required this.signatoryDesignation,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        id: json['id'] as String? ?? '',
        type: InvoiceType.fromJson(json['type'] as String? ?? 'invoice'),
        businessId: json['businessId'] as String? ?? '',
        invoiceNumber: json['invoiceNumber'] as String? ?? '',
        invoiceDate: json['invoiceDate'] as String? ?? '',
        dueDate: json['dueDate'] as String? ?? '',
        poNumber: json['poNumber'] as String? ?? '',
        currency: json['currency'] as String? ?? 'USD',
        status:
            InvoiceStatus.fromJson(json['status'] as String? ?? 'Draft'),
        clientId: json['clientId'] as String? ?? '',
        snapshotBusiness: json['snapshotBusiness'] != null
            ? SnapshotBusiness.fromJson(
                json['snapshotBusiness'] as Map<String, dynamic>)
            : null,
        snapshotClient: json['snapshotClient'] != null
            ? SnapshotClient.fromJson(
                json['snapshotClient'] as Map<String, dynamic>)
            : null,
        convertedFromQuote: json['convertedFromQuote'] as String?,
        lineItems: (json['lineItems'] as List<dynamic>?)
                ?.map((e) => LineItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        discountType: DiscountType.fromJson(
            json['discountType'] as String? ?? 'flat'),
        discountValue:
            (json['discountValue'] as num?)?.toDouble() ?? 0.0,
        taxLines: (json['taxLines'] as List<dynamic>?)
                ?.map((e) => TaxLine.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        shipping: (json['shipping'] as num?)?.toDouble() ?? 0.0,
        amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0.0,
        paymentTerms: json['paymentTerms'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
        termsConditions: json['termsConditions'] as String? ?? '',
        signatoryName: json['signatoryName'] as String? ?? '',
        signatoryDesignation: json['signatoryDesignation'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.toJson(),
        'businessId': businessId,
        'invoiceNumber': invoiceNumber,
        'invoiceDate': invoiceDate,
        'dueDate': dueDate,
        'poNumber': poNumber,
        'currency': currency,
        'status': status.toJson(),
        'clientId': clientId,
        if (snapshotBusiness != null)
          'snapshotBusiness': snapshotBusiness!.toJson(),
        if (snapshotClient != null) 'snapshotClient': snapshotClient!.toJson(),
        if (convertedFromQuote != null)
          'convertedFromQuote': convertedFromQuote,
        'lineItems': lineItems.map((e) => e.toJson()).toList(),
        'discountType': discountType.toJson(),
        'discountValue': discountValue,
        'taxLines': taxLines.map((e) => e.toJson()).toList(),
        'shipping': shipping,
        'amountPaid': amountPaid,
        'paymentTerms': paymentTerms,
        'notes': notes,
        'termsConditions': termsConditions,
        'signatoryName': signatoryName,
        'signatoryDesignation': signatoryDesignation,
      };

  Invoice copyWith({
    String? id,
    InvoiceType? type,
    String? businessId,
    String? invoiceNumber,
    String? invoiceDate,
    String? dueDate,
    String? poNumber,
    String? currency,
    InvoiceStatus? status,
    String? clientId,
    SnapshotBusiness? snapshotBusiness,
    SnapshotClient? snapshotClient,
    String? convertedFromQuote,
    List<LineItem>? lineItems,
    DiscountType? discountType,
    double? discountValue,
    List<TaxLine>? taxLines,
    double? shipping,
    double? amountPaid,
    String? paymentTerms,
    String? notes,
    String? termsConditions,
    String? signatoryName,
    String? signatoryDesignation,
  }) =>
      Invoice(
        id: id ?? this.id,
        type: type ?? this.type,
        businessId: businessId ?? this.businessId,
        invoiceNumber: invoiceNumber ?? this.invoiceNumber,
        invoiceDate: invoiceDate ?? this.invoiceDate,
        dueDate: dueDate ?? this.dueDate,
        poNumber: poNumber ?? this.poNumber,
        currency: currency ?? this.currency,
        status: status ?? this.status,
        clientId: clientId ?? this.clientId,
        snapshotBusiness: snapshotBusiness ?? this.snapshotBusiness,
        snapshotClient: snapshotClient ?? this.snapshotClient,
        convertedFromQuote: convertedFromQuote ?? this.convertedFromQuote,
        lineItems: lineItems ?? this.lineItems,
        discountType: discountType ?? this.discountType,
        discountValue: discountValue ?? this.discountValue,
        taxLines: taxLines ?? this.taxLines,
        shipping: shipping ?? this.shipping,
        amountPaid: amountPaid ?? this.amountPaid,
        paymentTerms: paymentTerms ?? this.paymentTerms,
        notes: notes ?? this.notes,
        termsConditions: termsConditions ?? this.termsConditions,
        signatoryName: signatoryName ?? this.signatoryName,
        signatoryDesignation: signatoryDesignation ?? this.signatoryDesignation,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Invoice && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Invoice(id: $id, type: ${type.name}, number: $invoiceNumber, status: ${status.label})';
}
