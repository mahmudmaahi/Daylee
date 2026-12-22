import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daylee/data/services/memory_category_service.dart';
import 'package:daylee/data/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
  });

  test('defaults contain the nine seed categories', () {
    final all = MemoryCategoryService.all();
    for (final c in [
      'food',
      'travel',
      'events',
      'social',
      'shopping',
      'education',
      'daily life',
      'entertainment',
      'others',
    ]) {
      expect(all.contains(c), isTrue, reason: 'missing $c');
    }
  });

  test('label title-cases multi-word keys', () {
    expect(MemoryCategoryService.label('daily life'), 'Daily Life');
    expect(MemoryCategoryService.label('food'), 'Food');
  });

  test('default category resolves a known icon', () {
    expect(MemoryCategoryService.icon('food'), isA<IconData>());
    expect(MemoryCategoryService.iconKeyFor('food'), isNotEmpty);
  });

  test('addCustom adds a category with its chosen icon; removeCustom works', () async {
    final key = await MemoryCategoryService.addCustom('Road Trips', 'car');
    expect(key, 'road trips');
    expect(MemoryCategoryService.all().contains('road trips'), isTrue);
    expect(MemoryCategoryService.iconKeyFor('road trips'), 'car');

    final removed = await MemoryCategoryService.removeCustom('road trips');
    expect(removed, isTrue);
    expect(MemoryCategoryService.all().contains('road trips'), isFalse);
  });

  test('a default category cannot be removed', () async {
    expect(await MemoryCategoryService.removeCustom('food'), isFalse);
  });
}
