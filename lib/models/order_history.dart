import 'cart_item.dart';

class OrderHistoryEntry {
  const OrderHistoryEntry({
    required this.id,
    required this.createdAt,
    required this.items,
  });

  final String id;
  final DateTime createdAt;
  final List<CartItem> items;

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'items': items.map((item) => item.toJson()).toList(),
      };

  factory OrderHistoryEntry.fromJson(Map<String, dynamic> json) =>
      OrderHistoryEntry(
        id: json['id'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        items: (json['items'] as List<dynamic>)
            .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AppSettings {
  const AppSettings({
    this.shopName = '',
    this.shopPhone = '',
    this.deliveryHeader =
        'Hello, please send the following medicines for home delivery:',
    this.deliveryFooter = 'Thank you!',
  });

  final String shopName;
  final String shopPhone;
  final String deliveryHeader;
  final String deliveryFooter;

  AppSettings copyWith({
    String? shopName,
    String? shopPhone,
    String? deliveryHeader,
    String? deliveryFooter,
  }) {
    return AppSettings(
      shopName: shopName ?? this.shopName,
      shopPhone: shopPhone ?? this.shopPhone,
      deliveryHeader: deliveryHeader ?? this.deliveryHeader,
      deliveryFooter: deliveryFooter ?? this.deliveryFooter,
    );
  }

  Map<String, dynamic> toJson() => {
        'shopName': shopName,
        'shopPhone': shopPhone,
        'deliveryHeader': deliveryHeader,
        'deliveryFooter': deliveryFooter,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        shopName: json['shopName'] as String? ?? '',
        shopPhone: json['shopPhone'] as String? ?? '',
        deliveryHeader: json['deliveryHeader'] as String? ??
            'Hello, please send the following medicines for home delivery:',
        deliveryFooter: json['deliveryFooter'] as String? ?? 'Thank you!',
      );
}
