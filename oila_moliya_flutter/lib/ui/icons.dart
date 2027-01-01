// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../data/database.dart';

/// Icons a category can have, by the name saved in the database.
const categoryIcons = <String, IconData>{
  'food': Icons.restaurant_rounded,
  'market': Icons.shopping_basket_rounded,
  'transport': Icons.directions_car_rounded,
  'utilities': Icons.bolt_rounded,
  'school': Icons.school_rounded,
  'health': Icons.medical_services_rounded,
  'clothes': Icons.dry_cleaning_rounded,
  'gift': Icons.card_giftcard_rounded,
  'salary': Icons.work_rounded,
  'business': Icons.storefront_rounded,
  'home': Icons.home_rounded,
  'phone': Icons.smartphone_rounded,
  'kids': Icons.child_care_rounded,
  'sport': Icons.sports_soccer_rounded,
  'fuel': Icons.local_gas_station_rounded,
  'cafe': Icons.local_cafe_rounded,
  'travel': Icons.flight_rounded,
  'pets': Icons.pets_rounded,
  'beauty': Icons.face_retouching_natural_rounded,
  'savings': Icons.savings_rounded,
  'loan': Icons.handshake_rounded,
  'other': Icons.more_horiz_rounded,
};

IconData categoryIcon(String key) =>
    categoryIcons[key] ?? Icons.more_horiz_rounded;

IconData accountIcon(String type) => switch (type) {
  'card' => Icons.credit_card_rounded,
  'savings' => Icons.savings_rounded,
  _ => Icons.payments_rounded,
};

String accountTypeName(AccountType type) => switch (type) {
  AccountType.cash => 'Naqd pul',
  AccountType.card => 'Karta',
  AccountType.savings => 'Jamgʻarma',
};

/// A round coloured badge with an icon, used for categories and accounts.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.25 : 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}
