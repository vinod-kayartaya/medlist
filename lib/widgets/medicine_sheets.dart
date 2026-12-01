import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/medicine.dart';
import '../state/medlist_controller.dart';

const _quickDosages = ['5 mg', '10 mg', '50 mg', '100 mg', '500 mg', '650 mg', '100 ml'];
const _quickQuantities = ['1', '2', '4', '10', '15', '30', '40'];
const _commonUnits = [
  'tablets',
  'strips',
  'bottles',
  'capsules',
  'tubes',
  'sachets',
  'boxes',
  'units',
];

Future<Medicine?> showMedicineFormSheet(
  BuildContext context,
  MedListController controller, {
  Medicine? existing,
  String initialName = '',
  bool offerAddToCart = false,
}) {
  return showModalBottomSheet<Medicine>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _MedicineFormSheet(
      controller: controller,
      existing: existing,
      initialName: initialName,
      offerAddToCart: offerAddToCart,
    ),
  );
}

class _MedicineFormSheet extends StatefulWidget {
  const _MedicineFormSheet({
    required this.controller,
    this.existing,
    this.initialName = '',
    this.offerAddToCart = false,
  });

  final MedListController controller;
  final Medicine? existing;
  final String initialName;
  final bool offerAddToCart;

  @override
  State<_MedicineFormSheet> createState() => _MedicineFormSheetState();
}

class _MedicineFormSheetState extends State<_MedicineFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _dosageController;
  late final TextEditingController _notesController;
  late MedicineType _selectedType;
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    final med = widget.existing;
    _nameController = TextEditingController(
      text: med?.name ?? widget.initialName,
    );
    _dosageController = TextEditingController(text: med?.dosage ?? '');
    _notesController = TextEditingController(text: med?.notes ?? '');
    _selectedType = med?.type ?? MedicineType.tablet;
    _isFavorite = med?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save({bool andAddToCart = false}) async {
    if (!_formKey.currentState!.validate()) return;

    Medicine saved;
    if (widget.existing != null) {
      saved = widget.existing!.copyWith(
        name: _nameController.text.trim(),
        type: _selectedType,
        dosage: _dosageController.text.trim(),
        isFavorite: _isFavorite,
        notes: _notesController.text.trim(),
      );
      await widget.controller.updateMedicine(saved);
    } else {
      saved = await widget.controller.addMedicine(
        name: _nameController.text.trim(),
        type: _selectedType,
        dosage: _dosageController.text.trim(),
        isFavorite: _isFavorite,
        notes: _notesController.text.trim(),
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop(saved);
    if (andAddToCart) {
      await showAddToCartSheet(context, widget.controller, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Edit Medicine' : 'Add New Medicine',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _isFavorite = !_isFavorite),
                    icon: Icon(
                      _isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                      color: _isFavorite ? const Color(0xFFF59E0B) : null,
                    ),
                    tooltip: 'Mark as regular monthly item',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Medicine Name (English or ಕನ್ನಡ)',
                  hintText: 'e.g. Dolo or ಡೋಲೋ',
                  prefixIcon: Icon(Icons.medication_outlined),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Enter medicine name' : null,
              ),
              const SizedBox(height: 16),
              Text(
                'Type',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MedicineType.values.map((type) {
                  final selected = type == _selectedType;
                  return ChoiceChip(
                    label: Text(type.label),
                    avatar: Icon(type.icon, size: 18),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedType = type),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dosageController,
                decoration: const InputDecoration(
                  labelText: 'Dosage / Strength (Optional)',
                  hintText: 'e.g. 650 mg, 10 mg, 100 ml',
                  prefixIcon: Icon(Icons.science_outlined),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _quickDosages.map((dose) {
                  return ActionChip(
                    label: Text(dose, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      _dosageController.text = dose;
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'e.g. Sugar free, Cipla brand, morning dose',
                  prefixIcon: Icon(Icons.note_outlined),
                ),
              ),
              const SizedBox(height: 20),
              if (widget.offerAddToCart && !isEditing) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _save(andAddToCart: false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Save Only'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _save(andAddToCart: true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Save & Add to Cart'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => _save(andAddToCart: false),
                    child: Text(isEditing ? 'Update Medicine' : 'Save to List'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showAddToCartSheet(
  BuildContext context,
  MedListController controller,
  Medicine medicine, {
  CartItem? existingCartItem,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _AddToCartSheet(
      controller: controller,
      medicine: medicine,
      existingCartItem: existingCartItem,
    ),
  );
}

class _AddToCartSheet extends StatefulWidget {
  const _AddToCartSheet({
    required this.controller,
    required this.medicine,
    this.existingCartItem,
  });

  final MedListController controller;
  final Medicine medicine;
  final CartItem? existingCartItem;

  @override
  State<_AddToCartSheet> createState() => _AddToCartSheetState();
}

class _AddToCartSheetState extends State<_AddToCartSheet> {
  late final TextEditingController _qtyController;
  late final TextEditingController _unitController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final item = widget.existingCartItem;
    _qtyController = TextEditingController(
      text: item?.quantity ?? widget.medicine.lastQuantity ?? '1',
    );
    _unitController = TextEditingController(
      text: item?.unit ?? widget.medicine.effectiveUnit,
    );
    _noteController = TextEditingController(text: item?.note ?? '');
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _unitController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _stepQuantity(int delta) {
    final current = int.tryParse(_qtyController.text.trim()) ?? 1;
    final next = (current + delta).clamp(1, 9999);
    setState(() => _qtyController.text = '$next');
  }

  Future<void> _submit() async {
    final qty = _qtyController.text.trim().isEmpty ? '1' : _qtyController.text.trim();
    final unit = _unitController.text.trim().isEmpty
        ? widget.medicine.effectiveUnit
        : _unitController.text.trim();

    if (widget.existingCartItem != null) {
      await widget.controller.updateCartItem(
        widget.existingCartItem!.copyWith(
          quantity: qty,
          unit: unit,
          note: _noteController.text.trim(),
        ),
      );
    } else {
      await widget.controller.addToCart(
        medicine: widget.medicine,
        quantity: qty,
        unit: unit,
        note: _noteController.text.trim(),
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.existingCartItem != null
              ? 'Updated ${widget.medicine.name} ($qty $unit)'
              : 'Added ${widget.medicine.name} ($qty $unit) to cart',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingCartItem != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      widget.medicine.type.color.withValues(alpha: 0.12),
                  child: Icon(
                    widget.medicine.type.icon,
                    color: widget.medicine.type.color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.medicine.displayTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (widget.medicine.type != MedicineType.none)
                        Text(
                          widget.medicine.type.label,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF64748B),
                              ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Quantity',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => _stepQuantity(-1),
                  icon: const Icon(Icons.remove_rounded),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 96,
                  child: TextField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  onPressed: () => _stepQuantity(1),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _quickQuantities.map((q) {
                return ActionChip(
                  label: Text(q),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _qtyController.text = q),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text(
              'Unit (tablets, strips, bottles, etc.)',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _unitController,
              decoration: const InputDecoration(
                hintText: 'e.g. tablets, strips, bottles',
                prefixIcon: Icon(Icons.straighten_rounded),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _commonUnits.map((u) {
                final selected =
                    _unitController.text.trim().toLowerCase() == u;
                return ChoiceChip(
                  label: Text(u, style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                  selected: selected,
                  onSelected: (_) => setState(() => _unitController.text = u),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Item Note (Optional)',
                hintText: 'e.g. Same brand only',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: _submit,
                icon: Icon(isEditing
                    ? Icons.check_rounded
                    : Icons.add_shopping_cart_rounded),
                label: Text(
                  isEditing ? 'Update Cart Item' : 'Add to Cart',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
