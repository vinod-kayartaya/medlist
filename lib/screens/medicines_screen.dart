import 'package:flutter/material.dart';
import '../models/medicine.dart';
import '../state/medlist_controller.dart';
import '../widgets/medicine_sheets.dart';
import 'bulk_import_screen.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key, required this.controller});

  final MedListController controller;

  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  final TextEditingController _searchController = TextEditingController();
  MedicineType? _selectedType;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(Medicine med) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Medicine?'),
        content: Text('Delete "${med.displayTitle}" from your saved list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.deleteMedicine(med.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text;
    final filtered = widget.controller.searchMedicines(
      query,
      typeFilter: _selectedType,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicines'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      BulkImportScreen(controller: widget.controller),
                ),
              );
            },
            icon: const Icon(Icons.playlist_add_rounded),
            tooltip: 'Bulk Import / Export',
          ),
          IconButton(
            onPressed: () => showMedicineFormSheet(
              context,
              widget.controller,
              offerAddToCart: true,
            ),
            icon: const Icon(Icons.add_circle_outline_rounded),
            tooltip: 'Add New Medicine',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search medicines (English / ಕನ್ನಡ)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text('All (${widget.controller.medicines.length})'),
                    selected: _selectedType == null,
                    onSelected: (_) => setState(() => _selectedType = null),
                  ),
                ),
                ...MedicineType.values.map((type) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(type.label),
                      selected: _selectedType == type,
                      onSelected: (selected) {
                        setState(() => _selectedType = selected ? type : null);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: filtered.isEmpty
                ? _EmptySearchState(
                    query: query.trim(),
                    onAddFromSearch: () async {
                      final added = await showMedicineFormSheet(
                        context,
                        widget.controller,
                        initialName: query.trim(),
                        offerAddToCart: true,
                      );
                      if (added != null && mounted) {
                        _searchController.clear();
                        setState(() => _selectedType = null);
                      }
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final med = filtered[index];
                      final inCart =
                          widget.controller.cartItemForMedicine(med.id);
                      return _MedicineCard(
                        medicine: med,
                        cartSummary: inCart != null
                            ? '${inCart.quantity} ${inCart.unit}'
                            : null,
                        onAddToCart: () => showAddToCartSheet(
                          context,
                          widget.controller,
                          med,
                        ),
                        onEdit: () => showMedicineFormSheet(
                          context,
                          widget.controller,
                          existing: med,
                        ),
                        onDelete: () => _confirmDelete(med),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptySearchState extends StatelessWidget {
  const _EmptySearchState({
    required this.query,
    required this.onAddFromSearch,
  });

  final String query;
  final VoidCallback onAddFromSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 36,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              query.isEmpty
                  ? 'No medicines in your list yet'
                  : 'No match found for "$query"',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              query.isEmpty
                  ? 'Tap below to add your first medicine or use Bulk Import.'
                  : 'Add it to your saved list so it is ready from next month.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAddFromSearch,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                query.isEmpty ? 'Add Medicine' : 'Add "$query" to list',
              ),
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({
    required this.medicine,
    required this.cartSummary,
    required this.onAddToCart,
    required this.onEdit,
    required this.onDelete,
  });

  final Medicine medicine;
  final String? cartSummary;
  final VoidCallback onAddToCart;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = medicine.type.color;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onAddToCart,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    medicine.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16.5,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (medicine.dosage.isNotEmpty) ...[
                          Text(
                            medicine.dosage,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                        if (medicine.type != MedicineType.none ||
                            medicine.lastQuantity != null)
                          Text(
                            medicine.type == MedicineType.none
                                ? 'Last: ${medicine.lastQuantity} ${medicine.effectiveUnit}'
                                : (medicine.lastQuantity != null
                                    ? '${medicine.type.label} • Last: ${medicine.lastQuantity} ${medicine.effectiveUnit}'
                                    : medicine.type.label),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                        if (medicine.notes.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            medicine.notes,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (cartSummary != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFCCFBF1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          cartSummary!,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ),
                    ),
                  IconButton(
                    onPressed: onAddToCart,
                    icon: const Icon(Icons.add_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(38, 38),
                      padding: EdgeInsets.zero,
                    ),
                    tooltip: 'Add to cart',
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      size: 22,
                      color: Color(0xFF475569),
                    ),
                    padding: EdgeInsets.zero,
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
