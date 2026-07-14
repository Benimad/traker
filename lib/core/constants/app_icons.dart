import 'package:flutter/material.dart';

/// Maps stable string keys to Material icons.
///
/// Icon keys (not code points) are persisted in Hive so that release builds
/// keep working with icon-font tree shaking enabled.
class AppIcons {
  AppIcons._();

  static const Map<String, IconData> all = {
    // Categories
    'food': Icons.restaurant_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'transport': Icons.directions_car_rounded,
    'bills': Icons.receipt_long_rounded,
    'health': Icons.favorite_rounded,
    'education': Icons.school_rounded,
    'entertainment': Icons.movie_rounded,
    'salary': Icons.work_rounded,
    'investment': Icons.trending_up_rounded,
    'gift': Icons.card_giftcard_rounded,
    'travel': Icons.flight_rounded,
    'groceries': Icons.local_grocery_store_rounded,
    'coffee': Icons.local_cafe_rounded,
    'pets': Icons.pets_rounded,
    'sports': Icons.sports_soccer_rounded,
    'home': Icons.home_rounded,
    'phone': Icons.phone_iphone_rounded,
    'kids': Icons.child_care_rounded,
    'beauty': Icons.spa_rounded,
    'freelance': Icons.laptop_mac_rounded,
    'business': Icons.storefront_rounded,
    'savings': Icons.savings_rounded,
    'other': Icons.category_rounded,
    // Goals
    'goal_car': Icons.directions_car_filled_rounded,
    'goal_home': Icons.house_rounded,
    'goal_travel': Icons.beach_access_rounded,
    'goal_phone': Icons.smartphone_rounded,
    'goal_gift': Icons.redeem_rounded,
    'goal_education': Icons.menu_book_rounded,
    'goal_emergency': Icons.health_and_safety_rounded,
    'goal_star': Icons.star_rounded,
  };

  /// Keys offered when creating a custom category.
  static const List<String> categoryKeys = [
    'food', 'shopping', 'transport', 'bills', 'health', 'education',
    'entertainment', 'salary', 'investment', 'gift', 'travel', 'groceries',
    'coffee', 'pets', 'sports', 'home', 'phone', 'kids', 'beauty',
    'freelance', 'business', 'savings', 'other',
  ];

  /// Keys offered when creating a savings goal.
  static const List<String> goalKeys = [
    'goal_star', 'goal_car', 'goal_home', 'goal_travel', 'goal_phone',
    'goal_gift', 'goal_education', 'goal_emergency', 'savings',
  ];

  /// Resolves an icon key, falling back to a generic category icon.
  static IconData resolve(String key) => all[key] ?? Icons.category_rounded;
}
