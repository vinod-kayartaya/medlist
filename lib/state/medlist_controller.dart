import 'package:flutter/foundation.dart';
import '../models/cart_item.dart';
import '../models/medicine.dart';
import '../models/order_history.dart';
import '../services/storage_service.dart';

class MedListController extends ChangeNotifier {
  MedListController({StorageService? storage})
      : _storage = storage ?? StorageService();

  final StorageService _storage;

  bool _isLoaded = false;
  List<Medicine> _medicines = [];
  List<CartItem> _cart = [];
  List<OrderHistoryEntry> _history = [];
  AppSettings _settings = const AppSettings();

  bool get isLoaded => _isLoaded;
  List<Medicine> get medicines => List.unmodifiable(_medicines);
  List<CartItem> get cart => List.unmodifiable(_cart);
  List<OrderHistoryEntry> get history => List.unmodifiable(_history);
  AppSettings get settings => _settings;

  Future<void> init() async {
    _medicines = List<Medicine>.from(await _storage.loadMedicines());
    _cart = List<CartItem>.from(await _storage.loadCart());
    _history = List<OrderHistoryEntry>.from(await _storage.loadHistory());
    _settings = await _storage.loadSettings();
    _sortMedicines();
    _isLoaded = true;
    notifyListeners();
  }

  void _sortMedicines() {
    _medicines.sort((a, b) {
      if (a.isFavorite != b.isFavorite) {
        return a.isFavorite ? -1 : 1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  }

  List<Medicine> searchMedicines(String query, {MedicineType? typeFilter}) {
    final q = query.trim().toLowerCase();
    return _medicines.where((m) {
      if (typeFilter != null && m.type != typeFilter) return false;
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.dosage.toLowerCase().contains(q) ||
          m.type.label.toLowerCase().contains(q) ||
          m.notes.toLowerCase().contains(q);
    }).toList();
  }

  Future<Medicine> addMedicine({
    required String name,
    required MedicineType type,
    String dosage = '',
    String? defaultUnit,
    bool isFavorite = false,
    String notes = '',
  }) async {
    final med = Medicine(
      id: 'med_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      type: type,
      dosage: dosage.trim(),
      defaultUnit: defaultUnit?.trim(),
      isFavorite: isFavorite,
      notes: notes.trim(),
    );
    _medicines.add(med);
    _sortMedicines();
    await _storage.saveMedicines(_medicines);
    notifyListeners();
    return med;
  }

  Future<void> updateMedicine(Medicine updated) async {
    final idx = _medicines.indexWhere((m) => m.id == updated.id);
    if (idx == -1) return;
    _medicines[idx] = updated;
    _sortMedicines();
    await _storage.saveMedicines(_medicines);
    notifyListeners();
  }

  Future<void> toggleFavorite(String medicineId) async {
    final idx = _medicines.indexWhere((m) => m.id == medicineId);
    if (idx == -1) return;
    _medicines[idx] =
        _medicines[idx].copyWith(isFavorite: !_medicines[idx].isFavorite);
    _sortMedicines();
    await _storage.saveMedicines(_medicines);
    notifyListeners();
  }

  Future<void> deleteMedicine(String medicineId) async {
    _medicines.removeWhere((m) => m.id == medicineId);
    await _storage.saveMedicines(_medicines);
    notifyListeners();
  }

  Future<int> bulkImport(List<Medicine> incoming) async {
    var addedCount = 0;
    for (final med in incoming) {
      final exists = _medicines.any((existing) =>
          existing.name.toLowerCase() == med.name.toLowerCase() &&
          existing.dosage.toLowerCase() == med.dosage.toLowerCase() &&
          existing.type == med.type);
      if (!exists) {
        _medicines.add(med);
        addedCount++;
      }
    }
    if (addedCount > 0) {
      _sortMedicines();
      await _storage.saveMedicines(_medicines);
      notifyListeners();
    }
    return addedCount;
  }

  Future<void> addToCart({
    required Medicine medicine,
    required String quantity,
    required String unit,
    String note = '',
  }) async {
    final cleanQty = quantity.trim().isEmpty ? '1' : quantity.trim();
    final cleanUnit = unit.trim().isEmpty ? medicine.effectiveUnit : unit.trim();

    final existingIdx = _cart.indexWhere((item) =>
        item.medicineId == medicine.id &&
        item.unit.toLowerCase() == cleanUnit.toLowerCase() &&
        item.note.trim().toLowerCase() == note.trim().toLowerCase());

    if (existingIdx != -1) {
      final existing = _cart[existingIdx];
      final oldNum = int.tryParse(existing.quantity);
      final addNum = int.tryParse(cleanQty);
      final mergedQty =
          (oldNum != null && addNum != null) ? '${oldNum + addNum}' : cleanQty;
      _cart[existingIdx] = existing.copyWith(quantity: mergedQty);
    } else {
      _cart.add(
        CartItem(
          id: 'cart_${DateTime.now().microsecondsSinceEpoch}',
          medicineId: medicine.id,
          name: medicine.name,
          type: medicine.type,
          dosage: medicine.dosage,
          quantity: cleanQty,
          unit: cleanUnit,
          note: note.trim(),
        ),
      );
    }

    // Remember last used quantity & unit on the medicine for next month!
    final medIdx = _medicines.indexWhere((m) => m.id == medicine.id);
    if (medIdx != -1) {
      _medicines[medIdx] = _medicines[medIdx].copyWith(
        lastQuantity: cleanQty,
        defaultUnit: cleanUnit,
      );
      await _storage.saveMedicines(_medicines);
    }

    await _storage.saveCart(_cart);
    notifyListeners();
  }

  Future<void> updateCartItem(CartItem updated) async {
    final idx = _cart.indexWhere((item) => item.id == updated.id);
    if (idx == -1) return;
    _cart[idx] = updated;
    await _storage.saveCart(_cart);
    notifyListeners();
  }

  Future<void> removeCartItem(String cartItemId) async {
    _cart.removeWhere((item) => item.id == cartItemId);
    await _storage.saveCart(_cart);
    notifyListeners();
  }

  Future<void> emptyCart() async {
    _cart.clear();
    await _storage.saveCart(_cart);
    notifyListeners();
  }

  Future<void> recordOrderToHistory() async {
    if (_cart.isEmpty) return;
    final entry = OrderHistoryEntry(
      id: 'ord_${DateTime.now().microsecondsSinceEpoch}',
      createdAt: DateTime.now(),
      items: List<CartItem>.from(_cart),
    );
    _history.insert(0, entry);
    await _storage.saveHistory(_history);
    notifyListeners();
  }

  Future<void> loadHistoryIntoCart(OrderHistoryEntry entry) async {
    _cart = entry.items
        .map((item) => item.copyWith(
              id: 'cart_${DateTime.now().microsecondsSinceEpoch}_${item.name.hashCode}',
            ))
        .toList();
    await _storage.saveCart(_cart);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await _storage.saveSettings(updated);
    notifyListeners();
  }

  String buildExportText() =>
      StorageService.formatOrderMessage(_cart, _settings);

  CartItem? cartItemForMedicine(String medicineId) {
    for (final item in _cart) {
      if (item.medicineId == medicineId) return item;
    }
    return null;
  }
}
