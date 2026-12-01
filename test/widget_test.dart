import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medlist/main.dart';
import 'package:medlist/models/cart_item.dart';
import 'package:medlist/models/medicine.dart';
import 'package:medlist/models/order_history.dart';
import 'package:medlist/services/storage_service.dart';

void main() {
  test('StorageService parses bulk lines in English and Kannada', () {
    final parsed = StorageService.parseBulkLines(
      'Dolo, Tablet, 650 mg\n'
      'Benadryl | Syrup | 100 ml\n'
      'ಡೋಲೋ',
    );
    expect(parsed.length, 3);
    expect(parsed[0].name, 'Dolo');
    expect(parsed[0].type, MedicineType.tablet);
    expect(parsed[0].dosage, '650 mg');
    expect(parsed[1].type, MedicineType.syrup);
    expect(parsed[2].name, 'ಡೋಲೋ');
    expect(parsed[2].type, MedicineType.tablet);
  });

  test('StorageService formats WhatsApp/SMS order message cleanly', () {
    final text = StorageService.formatOrderMessage(
      const [
        CartItem(
          id: '1',
          medicineId: 'm1',
          name: 'Dolo',
          type: MedicineType.tablet,
          dosage: '650 mg',
          quantity: '4',
          unit: 'strips',
        ),
        CartItem(
          id: '2',
          medicineId: 'm2',
          name: 'Benadryl',
          type: MedicineType.syrup,
          dosage: '100 ml',
          quantity: '2',
          unit: 'bottles',
        ),
        CartItem(
          id: '3',
          medicineId: 'm3',
          name: 'Cotton Roll',
          type: MedicineType.none,
          quantity: '1',
          unit: 'units',
        ),
      ],
      const AppSettings(),
    );
    expect(text, contains('1. Dolo 650 mg (Tablet) - 4 strips'));
    expect(text, contains('2. Benadryl 100 ml (Syrup) - 2 bottles'));
    expect(text, contains('3. Cotton Roll - 1 units'));
    expect(text, isNot(contains('(None)')));
  });

  testWidgets('Welcome screen opens Medicines and shows Add-to-list on empty search',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MedListApp());
    await tester.pumpAndSettle();

    expect(find.text('MedList'), findsOneWidget);
    await tester.ensureVisible(find.text('Open Medicine List'));
    await tester.tap(find.text('Open Medicine List'));
    await tester.pumpAndSettle();

    expect(find.text('Dolo'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Saridon');
    await tester.pumpAndSettle();

    expect(find.text('Add "Saridon" to list'), findsOneWidget);
  });
}
