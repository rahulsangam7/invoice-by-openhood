import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/helpers.dart';

const String _storageKey = 'openhood_invoice_data';
const String _defaultAccent = '#6366f1';

class AppState extends ChangeNotifier {
  List<BusinessProfile> businesses = [];
  String activeBusinessId = '';
  List<Client> clients = [];
  List<Invoice> invoices = [];
  int nextInvoiceNum = 1;
  int nextQuoteNum = 1;
  bool storageWarning = false;

  // ---------------------------------------------------------------------------
  // Getters
  // ---------------------------------------------------------------------------

  BusinessProfile get activeBusiness {
    final match = businesses.where((b) => b.id == activeBusinessId);
    if (match.isNotEmpty) return match.first;
    return businesses.first;
  }

  /// True when no business has been set up yet (first-run state).
  bool get needsOnboarding =>
      businesses.every((b) => b.name.isEmpty);

  List<Client> get activeClients =>
      clients.where((c) => c.businessId == activeBusinessId).toList();

  List<Invoice> get activeInvoices => invoices
      .where((i) => i.type == InvoiceType.invoice && i.businessId == activeBusinessId)
      .toList();

  List<Invoice> get activeQuotes => invoices
      .where((i) => i.type == InvoiceType.quote && i.businessId == activeBusinessId)
      .toList();

  /// All invoices + quotes for the active business (for unified Documents view).
  List<Invoice> get activeDocuments => invoices
      .where((i) => i.businessId == activeBusinessId)
      .toList();

  BusinessProfile? getBusiness(String id) {
    final match = businesses.where((b) => b.id == id);
    return match.isNotEmpty ? match.first : null;
  }

  Client? getClient(String id) {
    final match = clients.where((c) => c.id == id);
    return match.isNotEmpty ? match.first : null;
  }

  Invoice? getInvoice(String id) {
    final match = invoices.where((i) => i.id == id);
    return match.isNotEmpty ? match.first : null;
  }

  // ---------------------------------------------------------------------------
  // Initialisation
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _loadFromJson(data);
      } catch (_) {
        _createDefaults();
      }
    } else {
      _createDefaults();
    }

    lastBackupTimestamp = prefs.getString('openhood_last_backup');
    notifyListeners();
  }

  void _loadFromJson(Map<String, dynamic> data) {
    // --- Migrate businesses --------------------------------------------------
    if (data['businesses'] is List) {
      businesses = (data['businesses'] as List)
          .map((b) => BusinessProfile.fromJson(b as Map<String, dynamic>))
          .toList();
    } else if (data['business'] != null) {
      // Old single-business format
      final single =
          BusinessProfile.fromJson(data['business'] as Map<String, dynamic>);
      businesses = [single];
    } else {
      businesses = [];
    }

    // Ensure every business has id, currency and accentColor
    for (var i = 0; i < businesses.length; i++) {
      var b = businesses[i];
      if (b.id.isEmpty) {
        b = b.copyWith(id: uid());
      }
      if (b.currency.isEmpty) {
        b = b.copyWith(currency: 'USD');
      }
      if (b.accentColor.isEmpty) {
        b = b.copyWith(accentColor: _defaultAccent);
      }
      businesses[i] = b;
    }

    if (businesses.isEmpty) {
      businesses = [_emptyBusiness()];
    }

    // --- Active business id --------------------------------------------------
    activeBusinessId =
        data['activeBusinessId'] as String? ?? businesses.first.id;

    // --- Clients -------------------------------------------------------------
    if (data['clients'] is List) {
      clients = (data['clients'] as List)
          .map((c) => Client.fromJson(c as Map<String, dynamic>))
          .toList();
    } else {
      clients = [];
    }

    // Ensure every client has a businessId
    for (var i = 0; i < clients.length; i++) {
      if (clients[i].businessId.isEmpty) {
        clients[i] = clients[i].copyWith(businessId: activeBusinessId);
      }
    }

    // --- Invoices / Quotes ---------------------------------------------------
    if (data['invoices'] is List) {
      invoices = (data['invoices'] as List)
          .map((inv) => Invoice.fromJson(inv as Map<String, dynamic>))
          .toList();
    } else {
      invoices = [];
    }

    // Ensure every invoice has a businessId
    for (var i = 0; i < invoices.length; i++) {
      var inv = invoices[i];
      if (inv.businessId.isEmpty) {
        inv = inv.copyWith(businessId: activeBusinessId);
      }
      invoices[i] = inv;
    }

    // --- Counters ------------------------------------------------------------
    nextInvoiceNum = data['nextInvoiceNum'] as int? ?? 1;
    nextQuoteNum = data['nextQuoteNum'] as int? ?? 1;
  }

  void _createDefaults() {
    final biz = _emptyBusiness();
    businesses = [biz];
    activeBusinessId = biz.id;
    clients = [];
    invoices = [];
    nextInvoiceNum = 1;
    nextQuoteNum = 1;
  }

  BusinessProfile _emptyBusiness() {
    return BusinessProfile(
      id: uid(),
      name: '',
      email: '',
      phone: '',
      address: Address.empty(),
      website: '',
      taxId: '',
      currency: 'USD',
      accentColor: _defaultAccent,
      logo: '',
      paymentTerms: '',
      notes: '',
      termsConditions: '',
      signatoryName: '',
      signatoryDesignation: '',
    );
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  Future<void> _save() async {
    try {
      final data = {
        'businesses': businesses.map((b) => b.toJson()).toList(),
        'activeBusinessId': activeBusinessId,
        'clients': clients.map((c) => c.toJson()).toList(),
        'invoices': invoices.map((i) => i.toJson()).toList(),
        'nextInvoiceNum': nextInvoiceNum,
        'nextQuoteNum': nextQuoteNum,
      };
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(data));
      storageWarning = false;
    } catch (_) {
      storageWarning = true;
    }
  }

  // ---------------------------------------------------------------------------
  // Backup & Restore
  // ---------------------------------------------------------------------------

  String? lastBackupTimestamp;

  /// Returns full app data as a JSON string for backup.
  String exportBackupJson() {
    final data = {
      'version': 1,
      'backupDate': DateTime.now().toIso8601String(),
      'businesses': businesses.map((b) => b.toJson()).toList(),
      'activeBusinessId': activeBusinessId,
      'clients': clients.map((c) => c.toJson()).toList(),
      'invoices': invoices.map((i) => i.toJson()).toList(),
      'nextInvoiceNum': nextInvoiceNum,
      'nextQuoteNum': nextQuoteNum,
    };
    return jsonEncode(data);
  }

  /// Restores all app data from a backup JSON string.
  Future<bool> importBackupJson(String jsonStr) async {
    try {
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      _loadFromJson(data);
      await _save();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Save last backup timestamp.
  Future<void> setLastBackupTimestamp(String ts) async {
    lastBackupTimestamp = ts;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('openhood_last_backup', ts);
    notifyListeners();
  }

  /// Load last backup timestamp from prefs.
  Future<void> loadLastBackupTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    lastBackupTimestamp = prefs.getString('openhood_last_backup');
  }

  // ---------------------------------------------------------------------------
  // Business CRUD
  // ---------------------------------------------------------------------------

  void setActiveBusiness(String id) {
    activeBusinessId = id;
    _save();
    notifyListeners();
  }

  void addBusiness(BusinessProfile b) {
    businesses.add(b);
    _save();
    notifyListeners();
  }

  void updateBusiness(String id, BusinessProfile updated) {
    final idx = businesses.indexWhere((b) => b.id == id);
    if (idx != -1) {
      businesses[idx] = updated;
    }
    _save();
    notifyListeners();
  }

  void deleteBusiness(String bizId) {
    // Cascade delete clients and invoices belonging to this business
    clients.removeWhere((c) => c.businessId == bizId);
    invoices.removeWhere((i) => i.businessId == bizId);
    businesses.removeWhere((b) => b.id == bizId);

    // If last business was deleted, create a fresh empty one
    if (businesses.isEmpty) {
      final fresh = _emptyBusiness();
      businesses.add(fresh);
      activeBusinessId = fresh.id;
    } else if (activeBusinessId == bizId) {
      activeBusinessId = businesses.first.id;
    }

    _save();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Client CRUD
  // ---------------------------------------------------------------------------

  void addClient(Client c) {
    clients.add(c);
    _save();
    notifyListeners();
  }

  void updateClient(String id, Client updated) {
    final idx = clients.indexWhere((c) => c.id == id);
    if (idx != -1) {
      clients[idx] = updated;
    }
    _save();
    notifyListeners();
  }

  void deleteClient(String id) {
    clients.removeWhere((c) => c.id == id);
    _save();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Invoice / Quote creation
  // ---------------------------------------------------------------------------

  Invoice createNew(String docType) {
    final biz = activeBusiness;
    final dateStr = today();
    final dueDateStr = addDays(dateStr, 30);

    String number;
    InvoiceType type;
    if (docType == 'quote') {
      number = 'QUO-${nextQuoteNum.toString().padLeft(4, '0')}';
      type = InvoiceType.quote;
    } else {
      number = 'INV-${nextInvoiceNum.toString().padLeft(4, '0')}';
      type = InvoiceType.invoice;
    }

    return Invoice(
      id: uid(),
      type: type,
      invoiceNumber: number,
      businessId: biz.id,
      currency: biz.currency,
      snapshotBusiness: snapBusiness(biz),
      snapshotClient: null,
      clientId: '',
      invoiceDate: dateStr,
      dueDate: dueDateStr,
      poNumber: '',
      status: InvoiceStatus.draft,
      lineItems: [
        LineItem(
          id: uid(),
          description: '',
          hsnSac: '',
          quantity: 1,
          unit: '',
          unitPrice: 0,
          taxPercent: 0,
        ),
      ],
      discountType: DiscountType.flat,
      discountValue: 0,
      taxLines: [],
      shipping: 0,
      amountPaid: 0,
      paymentTerms: biz.paymentTerms,
      notes: biz.notes,
      termsConditions: biz.termsConditions,
      signatoryName: biz.signatoryName,
      signatoryDesignation: biz.signatoryDesignation,
    );
  }

  // ---------------------------------------------------------------------------
  // Invoice CRUD
  // ---------------------------------------------------------------------------

  void addInvoice(Invoice inv) {
    invoices.add(inv);
    // Bump the counter atomically so it persists with the invoice
    if (inv.type == InvoiceType.invoice) {
      nextInvoiceNum++;
    } else if (inv.type == InvoiceType.quote) {
      nextQuoteNum++;
    }
    _save();
    notifyListeners();
  }

  void updateInvoice(String id, Invoice updated) {
    final idx = invoices.indexWhere((i) => i.id == id);
    if (idx != -1) {
      invoices[idx] = updated;
    }
    _save();
    notifyListeners();
  }

  void deleteInvoice(String id) {
    invoices.removeWhere((i) => i.id == id);
    _save();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Quote → Invoice conversion
  // ---------------------------------------------------------------------------

  String convertQuoteToInvoice(String quoteId) {
    final qIdx = invoices.indexWhere((i) => i.id == quoteId);
    if (qIdx == -1) return '';

    final quote = invoices[qIdx];

    // Guard against double conversion
    if (quote.status == InvoiceStatus.accepted || quote.type != InvoiceType.quote) return '';

    final dateStr = today();
    final dueDateStr = addDays(dateStr, 30);
    final invNumber = 'INV-${nextInvoiceNum.toString().padLeft(4, '0')}';
    nextInvoiceNum++;

    final newInvoice = quote.copyWith(
      id: uid(),
      type: InvoiceType.invoice,
      invoiceNumber: invNumber,
      invoiceDate: dateStr,
      dueDate: dueDateStr,
      status: InvoiceStatus.draft,
      convertedFromQuote: quoteId,
    );

    invoices.add(newInvoice);

    // Mark original quote as Accepted
    invoices[qIdx] = quote.copyWith(status: InvoiceStatus.accepted);

    _save();
    notifyListeners();

    return newInvoice.id;
  }

  // ---------------------------------------------------------------------------
  // Aggregation
  // ---------------------------------------------------------------------------

  double clientReceivable(String clientId) {
    return invoices
        .where((i) =>
            i.clientId == clientId &&
            i.type == InvoiceType.invoice &&
            i.status != InvoiceStatus.paid)
        .fold(0.0, (sum, i) {
      // Simple subtotal from line items
      var subtotal = 0.0;
      for (final item in i.lineItems) {
        subtotal += item.quantity * item.unitPrice;
      }
      return sum + subtotal - i.amountPaid;
    });
  }

  // ---------------------------------------------------------------------------
  // Import
  // ---------------------------------------------------------------------------

  void importClients(List<Client> imported) {
    clients.addAll(imported);
    _save();
    notifyListeners();
  }

  void importInvoices(List<Invoice> imported) {
    invoices.addAll(imported);
    _save();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Snapshot helpers
  // ---------------------------------------------------------------------------

  SnapshotBusiness snapBusiness(BusinessProfile b) {
    return SnapshotBusiness(
      name: b.name,
      email: b.email,
      phone: b.phone,
      address: b.address,
      logo: b.logo,
      website: b.website,
      taxId: b.taxId,
      accentColor: b.accentColor,
    );
  }

  SnapshotClient snapClient(Client c) {
    return SnapshotClient(
      companyName: c.companyName,
      contactPerson: c.contactPerson,
      email: c.email,
      phone: c.phone,
      address: c.address,
      taxId: c.taxId,
    );
  }

  void dismissStorageWarning() {
    storageWarning = false;
    notifyListeners();
  }
}
