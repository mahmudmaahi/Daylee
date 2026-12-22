import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import 'storage_service.dart';

/// Categories for memories — nine built-in plus user-defined ones. Each
/// category has a normalized key, a display label, an icon (chosen from a
/// curated set, stored as a stable key) and a colour.
class MemoryCategoryService {
  MemoryCategoryService._();

  static const String _customKey = 'memory_custom_categories_v1';

  /// Built-in categories, in display order.
  static const List<String> defaults = [
    'food',
    'travel',
    'events',
    'social',
    'shopping',
    'education',
    'daily life',
    'entertainment',
    'others',
  ];

  static const Map<String, String> _defaultIcons = {
    'food': 'restaurant',
    'travel': 'flight',
    'events': 'celebration',
    'social': 'group',
    'shopping': 'shopping',
    'education': 'school',
    'daily life': 'home',
    'entertainment': 'movie',
    'others': 'category',
  };

  /// The curated icon set custom categories can pick from.
  static const Map<String, IconData> icons = {
    'restaurant': Icons.restaurant_rounded,
    'flight': Icons.flight_rounded,
    'celebration': Icons.celebration_rounded,
    'group': Icons.groups_rounded,
    'shopping': Icons.shopping_bag_rounded,
    'school': Icons.school_rounded,
    'home': Icons.home_rounded,
    'movie': Icons.movie_rounded,
    'category': Icons.auto_awesome_rounded,
    'car': Icons.directions_car_rounded,
    'beach': Icons.beach_access_rounded,
    'coffee': Icons.local_cafe_rounded,
    'music': Icons.music_note_rounded,
    'sports': Icons.sports_basketball_rounded,
    'pets': Icons.pets_rounded,
    'nature': Icons.park_rounded,
    'book': Icons.menu_book_rounded,
    'camera': Icons.photo_camera_rounded,
    'heart': Icons.favorite_rounded,
    'star': Icons.star_rounded,
    'work': Icons.work_rounded,
    'fitness': Icons.fitness_center_rounded,
  };

  static String normalize(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static bool isDefault(String category) => defaults.contains(normalize(category));

  static List<Map<String, String>> _customRaw() {
    final raw = StorageService.getString(_customKey);
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return [
          for (final e in decoded)
            if (e is Map && e['name'] != null)
              {
                'name': normalize(e['name'].toString()),
                'icon': (e['icon'] as String?) ?? 'category',
              },
        ];
      }
    } catch (_) {}
    return const [];
  }

  /// All category keys: the nine defaults first, then custom ones.
  static List<String> all() {
    final list = [...defaults];
    for (final c in _customRaw()) {
      final n = c['name']!;
      if (n.isNotEmpty && !list.contains(n)) list.add(n);
    }
    return list;
  }

  /// Adds a custom category with a chosen icon key; returns the normalized
  /// name, or null when empty.
  static Future<String?> addCustom(String name, String iconKey) async {
    final n = normalize(name);
    if (n.isEmpty) return null;
    if (all().contains(n)) return n;
    final custom = [..._customRaw(), {'name': n, 'icon': iconKey}];
    await StorageService.setString(_customKey, jsonEncode(custom));
    return n;
  }

  static Future<bool> removeCustom(String category) async {
    final n = normalize(category);
    if (n.isEmpty || isDefault(n)) return false;
    final custom = _customRaw().where((c) => c['name'] != n).toList();
    await StorageService.setString(_customKey, jsonEncode(custom));
    return true;
  }

  static String label(String value) {
    if (value.isEmpty) return value;
    return value
        .split(' ')
        .map((w) =>
            w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  static String iconKeyFor(String category) {
    final n = normalize(category);
    final def = _defaultIcons[n];
    if (def != null) return def;
    for (final c in _customRaw()) {
      if (c['name'] == n) return c['icon'] ?? 'category';
    }
    return 'category';
  }

  static IconData icon(String category) =>
      icons[iconKeyFor(category)] ?? Icons.auto_awesome_rounded;

  static const List<Color> _palette = [
    AppColors.sand,
    AppColors.sage,
    AppColors.accentPink,
    AppColors.info,
    AppColors.primary,
    Color(0xFF9C6F8E),
    Color(0xFF5E82A8),
    AppColors.tertiary,
  ];

  static Color color(String category) {
    final n = normalize(category);
    final i = defaults.indexOf(n);
    if (i >= 0) return _palette[i % _palette.length];
    return _palette[n.hashCode.abs() % _palette.length];
  }
}
