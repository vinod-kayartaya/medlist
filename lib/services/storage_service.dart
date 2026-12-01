import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/cart_item.dart';
import '../models/medicine.dart';
import '../models/order_history.dart';

class StorageService {
  static const _medicinesKey = 'medlist_medicines_v1';
  static const _cartKey = 'medlist_cart_v1';
  static const _historyKey = 'medlist_history_v1';
  static const _settingsKey = 'medlist_settings_v1';
  static const _seededKey = 'medlist_seeded_v1';

  Future<List<Medicine>> loadMedicines() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_medicinesKey);
    if (raw == null) {
      final alreadySeeded = prefs.getBool(_seededKey) ?? false;
      if (!alreadySeeded) {
        final starter = _starterMedicines();
        await saveMedicines(starter);
        await prefs.setBool(_seededKey, true);
        return starter;
      }
      return [];
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Medicine.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveMedicines(List<Medicine> medicines) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _medicinesKey,
      jsonEncode(medicines.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<CartItem>> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cartKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveCart(List<CartItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cartKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<OrderHistoryEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => OrderHistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHistory(List<OrderHistoryEntry> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(history.take(20).map((e) => e.toJson()).toList()),
    );
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null) return const AppSettings();
    return AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  static String formatOrderMessage(
    List<CartItem> items,
    AppSettings settings,
  ) {
    final buffer = StringBuffer();
    if (settings.deliveryHeader.trim().isNotEmpty) {
      buffer.writeln(settings.deliveryHeader.trim());
      buffer.writeln();
    }
    for (var i = 0; i < items.length; i++) {
      buffer.writeln(items[i].toOrderLine(i + 1));
    }
    if (settings.deliveryFooter.trim().isNotEmpty) {
      buffer.writeln();
      buffer.write(settings.deliveryFooter.trim());
    }
    return buffer.toString().trim();
  }

  /// Parses bulk lines in flexible formats:
  /// - "Dolo, Tablet, 650 mg"
  /// - "Benadryl | Syrup | 100 ml"
  /// - "Crocin" (defaults to Tablet)
  static List<Medicine> parseBulkLines(String rawText) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final results = <Medicine>[];
    final now = DateTime.now().microsecondsSinceEpoch;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final parts = line.contains('|')
          ? line.split('|').map((p) => p.trim()).toList()
          : line.split(',').map((p) => p.trim()).toList();

      final name = parts.isNotEmpty ? parts[0] : '';
      if (name.isEmpty) continue;

      final type = parts.length > 1 && parts[1].isNotEmpty
          ? MedicineType.fromString(parts[1])
          : MedicineType.tablet;
      final dosage = parts.length > 2 ? parts[2] : '';
      final notes = parts.length > 3 ? parts.sublist(3).join(', ') : '';

      results.add(
        Medicine(
          id: 'med_${now}_$i',
          name: name,
          type: type,
          dosage: dosage,
          notes: notes,
        ),
      );
    }
    return results;
  }

  static List<Medicine> _starterMedicines() => const [
        Medicine(
          id: 'seed_1',
          name: 'Dolo',
          type: MedicineType.tablet,
          dosage: '650 mg',
          defaultUnit: 'strips',
          isFavorite: true,
        ),
        Medicine(
          id: 'seed_2',
          name: 'Metformin',
          type: MedicineType.tablet,
          dosage: '500 mg',
          defaultUnit: 'tablets',
          isFavorite: true,
        ),
        Medicine(
          id: 'seed_3',
          name: 'Pan-D',
          type: MedicineType.capsule,
          dosage: '40 mg',
          defaultUnit: 'strips',
          isFavorite: true,
        ),
        Medicine(
          id: 'seed_4',
          name: 'Benadryl Cough Formula',
          type: MedicineType.syrup,
          dosage: '100 ml',
          defaultUnit: 'bottles',
        ),
        Medicine(
          id: 'seed_5',
          name: 'Amlodipine',
          type: MedicineType.tablet,
          dosage: '5 mg',
          defaultUnit: 'tablets',
        ),
      ];
}
