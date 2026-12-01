import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/cart_item.dart';
import '../models/medicine.dart';
import '../state/medlist_controller.dart';
import '../widgets/medicine_sheets.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key, required this.controller});

  final MedListController controller;

  Future<void> _confirmEmptyCart(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Empty Cart?'),
        content: const Text('Remove all items from your current order cart?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text('Empty Cart'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.emptyCart();
    }
  }

  Future<void> _shareMessage(BuildContext context) async {
    final text = controller.buildExportText();
    await controller.recordOrderToHistory();
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: 'Medicine Order List',
      ),
    );
  }

  Future<void> _sendViaWhatsApp(BuildContext context) async {
    final text = controller.buildExportText();
    await controller.recordOrderToHistory();

    final phone = controller.settings.shopPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final encoded = Uri.encodeComponent(text);
    final waUri = phone.isNotEmpty
        ? Uri.parse('https://wa.me/$phone?text=$encoded')
        : Uri.parse('whatsapp://send?text=$encoded');

    final launched = await launchUrl(
      waUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      // Fallback to native share sheet if WhatsApp URL scheme is unavailable
      await SharePlus.instance.share(ShareParams(text: text));
    }
  }

  Future<void> _copyMessage(BuildContext context) async {
    final text = controller.buildExportText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Order message copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _stepCartItem(CartItem item, int delta) {
    final current = int.tryParse(item.quantity);
    if (current == null) return;
    final next = current + delta;
    if (next <= 0) {
      controller.removeCartItem(item.id);
      return;
    }
    controller.updateCartItem(item.copyWith(quantity: '$next'));
  }

  void _editCartItem(BuildContext context, CartItem item) {
    final placeholderMed = Medicine(
      id: item.medicineId,
      name: item.name,
      type: item.type,
      dosage: item.dosage,
      defaultUnit: item.unit,
    );
    showAddToCartSheet(
      context,
      controller,
      placeholderMed,
      existingCartItem: item,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = controller.cart;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Cart (${items.length})'),
        actions: [
          if (items.isNotEmpty)
            TextButton.icon(
              onPressed: () => _confirmEmptyCart(context),
              icon: const Icon(Icons.delete_sweep_outlined, size: 20),
              label: const Text('Empty'),
              style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.shopping_cart_outlined,
                        size: 38,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your cart is empty',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add medicines from the Medicines tab, or load a previous monthly order from History.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      ...items.map((item) {
                        final numericQty = int.tryParse(item.quantity) != null;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            margin: EdgeInsets.zero,
                            child: InkWell(
                              onTap: () => _editCartItem(context, item),
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 14, 8, 10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: Text(
                                          item.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (item.dosage.isNotEmpty &&
                                                  item.type !=
                                                      MedicineType.none)
                                                Text(
                                                  '${item.dosage} • ${item.type.label}',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: Color(0xFF475569),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                )
                                              else if (item.dosage.isNotEmpty)
                                                Text(
                                                  item.dosage,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: Color(0xFF475569),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                )
                                              else if (item.type !=
                                                  MedicineType.none)
                                                Text(
                                                  item.type.label,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    color: Color(0xFF475569),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${item.quantity} ${item.unit}',
                                                style: TextStyle(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              if (item.note.isNotEmpty)
                                                Text(
                                                  item.note,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (numericQty) ...[
                                          IconButton(
                                            onPressed: () =>
                                                _stepCartItem(item, -1),
                                            icon: const Icon(Icons
                                                .remove_circle_outline_rounded),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                          IconButton(
                                            onPressed: () =>
                                                _stepCartItem(item, 1),
                                            icon: const Icon(Icons
                                                .add_circle_outline_rounded),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ],
                                        IconButton(
                                          onPressed: () =>
                                              _editCartItem(context, item),
                                          icon: const Icon(Icons.edit_outlined,
                                              size: 20),
                                          visualDensity: VisualDensity.compact,
                                          tooltip: 'Edit item',
                                        ),
                                        IconButton(
                                          onPressed: () => controller
                                              .removeCartItem(item.id),
                                          icon: Icon(
                                            Icons.delete_outline_rounded,
                                            size: 20,
                                            color: Colors.red.shade600,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          tooltip: 'Remove item',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        color: const Color(0xFFF8FAFC),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.message_outlined,
                                    size: 18,
                                    color: Color(0xFF475569),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Message Preview',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF334155),
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: () => _copyMessage(context),
                                    icon: const Icon(Icons.copy_rounded,
                                        size: 16),
                                    label: const Text('Copy'),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 12),
                              SelectableText(
                                controller.buildExportText(),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  height: 1.45,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _shareMessage(context),
                          icon: const Icon(Icons.share_rounded),
                          label: const Text('SMS / Share'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () => _sendViaWhatsApp(context),
                          icon: const Icon(Icons.send_rounded),
                          label: const Text(
                            'Send on WhatsApp',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF15803D),
                            minimumSize: const Size.fromHeight(50),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
