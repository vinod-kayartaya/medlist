import 'package:flutter/material.dart';

enum MedicineType {
  tablet('Tablet', 'tablets', Icons.medication_rounded, Color(0xFF0F766E)),
  capsule('Capsule', 'capsules', Icons.medication_liquid_rounded, Color(0xFF0369A1)),
  syrup('Syrup', 'bottles', Icons.local_drink_rounded, Color(0xFFB45309)),
  drops('Drops', 'bottles', Icons.water_drop_rounded, Color(0xFF1D4ED8)),
  ointment('Ointment', 'tubes', Icons.healing_rounded, Color(0xFF7C3AED)),
  injection('Injection', 'vials', Icons.vaccines_rounded, Color(0xFFBE123C)),
  inhaler('Inhaler', 'units', Icons.air_rounded, Color(0xFF047857)),
  powder('Powder', 'sachets', Icons.grain_rounded, Color(0xFF9333EA)),
  other('Other', 'units', Icons.medical_services_rounded, Color(0xFF475569)),
  none('None', 'units', Icons.do_not_disturb_on_outlined, Color(0xFF64748B));

  const MedicineType(this.label, this.defaultUnit, this.icon, this.color);

  final String label;
  final String defaultUnit;
  final IconData icon;
  final Color color;

  static MedicineType fromString(String value) {
    final normalized = value.trim().toLowerCase();
    for (final type in MedicineType.values) {
      if (type.name.toLowerCase() == normalized ||
          type.label.toLowerCase() == normalized) {
        return type;
      }
    }
    return MedicineType.other;
  }
}

class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.type,
    this.dosage = '',
    this.defaultUnit,
    this.lastQuantity,
    this.isFavorite = false,
    this.notes = '',
  });

  final String id;
  final String name;
  final MedicineType type;
  final String dosage;
  final String? defaultUnit;
  final String? lastQuantity;
  final bool isFavorite;
  final String notes;

  String get effectiveUnit =>
      (defaultUnit != null && defaultUnit!.trim().isNotEmpty)
          ? defaultUnit!.trim()
          : type.defaultUnit;

  String get displayTitle {
    if (dosage.trim().isEmpty) return name;
    return '$name ($dosage)';
  }

  Medicine copyWith({
    String? id,
    String? name,
    MedicineType? type,
    String? dosage,
    String? defaultUnit,
    String? lastQuantity,
    bool? isFavorite,
    String? notes,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      dosage: dosage ?? this.dosage,
      defaultUnit: defaultUnit ?? this.defaultUnit,
      lastQuantity: lastQuantity ?? this.lastQuantity,
      isFavorite: isFavorite ?? this.isFavorite,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type.name,
        'dosage': dosage,
        'defaultUnit': defaultUnit,
        'lastQuantity': lastQuantity,
        'isFavorite': isFavorite,
        'notes': notes,
      };

  factory Medicine.fromJson(Map<String, dynamic> json) => Medicine(
        id: json['id'] as String,
        name: json['name'] as String,
        type: MedicineType.fromString(json['type'] as String? ?? 'tablet'),
        dosage: json['dosage'] as String? ?? '',
        defaultUnit: json['defaultUnit'] as String?,
        lastQuantity: json['lastQuantity'] as String?,
        isFavorite: json['isFavorite'] as bool? ?? false,
        notes: json['notes'] as String? ?? '',
      );
}
