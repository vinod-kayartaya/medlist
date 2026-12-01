import 'package:flutter/material.dart';
import '../models/order_history.dart';
import '../state/medlist_controller.dart';

class HistorySettingsScreen extends StatefulWidget {
  const HistorySettingsScreen({
    super.key,
    required this.controller,
    required this.onLoadedToCart,
  });

  final MedListController controller;
  final VoidCallback onLoadedToCart;

  @override
  State<HistorySettingsScreen> createState() => _HistorySettingsScreenState();
}

class _HistorySettingsScreenState extends State<HistorySettingsScreen> {
  late final TextEditingController _shopNameController;
  late final TextEditingController _shopPhoneController;
  late final TextEditingController _headerController;
  late final TextEditingController _footerController;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _shopNameController = TextEditingController(text: s.shopName);
    _shopPhoneController = TextEditingController(text: s.shopPhone);
    _headerController = TextEditingController(text: s.deliveryHeader);
    _footerController = TextEditingController(text: s.deliveryFooter);
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _shopPhoneController.dispose();
    _headerController.dispose();
    _footerController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    await widget.controller.updateSettings(
      AppSettings(
        shopName: _shopNameController.text.trim(),
        shopPhone: _shopPhoneController.text.trim(),
        deliveryHeader: _headerController.text.trim(),
        deliveryFooter: _footerController.text.trim(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Message & shop settings saved')),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hour:$min $amPm';
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.controller.history;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('History & Shop Setup')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Past Orders (1-Tap Repeat)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Orders you send via WhatsApp or SMS will appear here so you can repeat last month’s list in one tap.',
                  style: TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          else
            ...history.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _formatDate(entry.createdAt),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              FilledButton.tonal(
                                onPressed: () async {
                                  await widget.controller
                                      .loadHistoryIntoCart(entry);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Loaded ${entry.items.length} items into Cart',
                                      ),
                                    ),
                                  );
                                  widget.onLoadedToCart();
                                },
                                child: const Text('Load to Cart'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.items
                                .map((i) => '${i.name} (${i.quantity} ${i.unit})')
                                .join(', '),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF475569),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
          const SizedBox(height: 20),
          Text(
            'Medical Shop & Message Template',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _shopNameController,
                    decoration: const InputDecoration(
                      labelText: 'Medical Shop Name (Optional)',
                      hintText: 'e.g. Sri Lakshmi Medicals',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _shopPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Shop WhatsApp Number (with country code)',
                      hintText: 'e.g. 9198XXXXXXXX (optional)',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _headerController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Message Greeting / Header',
                      prefixIcon: Icon(Icons.short_text_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _footerController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Delivery Address / Footer',
                      hintText: 'e.g. Please deliver to #12, 4th Cross...',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: _saveSettings,
                      child: const Text('Save Template Settings'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
