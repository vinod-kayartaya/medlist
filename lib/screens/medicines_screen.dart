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
                        onToggleFavorite: () =>
                            widget.controller.toggleFavorite(med.id),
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
    required this.onToggleFavorite,
    required this.onAddToCart,
    required this.onEdit,
    required this.onDelete,
  });

  final Medicine medicine;
  final String? cartSummary;
  final VoidCallback onToggleFavorite;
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(medicine.type.icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            medicine.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (medicine.dosage.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              medicine.dosage,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          medicine.type.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                        if (medicine.lastQuantity != null)
                          Text(
                            'Last: ${medicine.lastQuantity} ${medicine.effectiveUnit}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                      ],
                    ),
                    if (medicine.notes.isNotEmpty) ...[
                      const SizedBox(height: 3),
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
              IconButton(
                onPressed: onToggleFavorite,
                icon: Icon(
                  medicine.isFavorite
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: medicine.isFavorite
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF94A3B8),
                  size: 22,
                ),
                visualDensity: VisualDensity.compact,
                tooltip: 'Favorite',
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: Color(0xFF64748B),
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
              const SizedBox(width: 2),
              cartSummary != null
                  ? FilledButton.tonal(
                      onPressed: onAddToCart,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                      ),
                      child: Text(
                        cartSummary!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : FilledButton(
                      onPressed: onAddToCart,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                      ),
                      child: const Text(
                        '+ Add',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
