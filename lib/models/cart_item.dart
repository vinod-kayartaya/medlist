import 'medicine.dart';

class CartItem {
  const CartItem({
    required this.id,
    required this.medicineId,
    required this.name,
    required this.type,
    this.dosage = '',
    required this.quantity,
    required this.unit,
    this.note = '',
  });

  final String id;
  final String medicineId;
  final String name;
  final MedicineType type;
  final String dosage;
  final String quantity;
  final String unit;
  final String note;

  CartItem copyWith({
    String? id,
    String? medicineId,
    String? name,
    MedicineType? type,
    String? dosage,
    String? quantity,
    String? unit,
    String? note,
  }) {
    return CartItem(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      name: name ?? this.name,
      type: type ?? this.type,
      dosage: dosage ?? this.dosage,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      note: note ?? this.note,
    );
  }

  String toOrderLine(int index) {
    final dosagePart = dosage.trim().isNotEmpty ? ' ${dosage.trim()}' : '';
    final typePart = type == MedicineType.none ? '' : ' (${type.label})';
    final notePart = note.trim().isNotEmpty ? ' [${note.trim()}]' : '';
    return '$index. $name$dosagePart$typePart - $quantity $unit$notePart';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'medicineId': medicineId,
        'name': name,
        'type': type.name,
        'dosage': dosage,
        'quantity': quantity,
        'unit': unit,
        'note': note,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        id: json['id'] as String,
        medicineId: json['medicineId'] as String? ?? '',
        name: json['name'] as String,
        type: MedicineType.fromString(json['type'] as String? ?? 'tablet'),
        dosage: json['dosage'] as String? ?? '',
        quantity: json['quantity'] as String? ?? '1',
        unit: json['unit'] as String? ?? 'units',
        note: json['note'] as String? ?? '',
      );
}
