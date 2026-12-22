import 'package:flutter_test/flutter_test.dart';
import 'package:daylee/features/memories/models/memory_item.dart';
import 'package:daylee/features/memories/controllers/memory_queries.dart';

MemoryItem mk(
  String id,
  DateTime moment, {
  String category = 'others',
  List<String> tags = const [],
  String place = '',
  String title = 'x',
  String description = '',
  bool favorite = false,
  double? lat,
  double? lon,
}) =>
    MemoryItem(
      id: id,
      title: title,
      momentMs: moment.millisecondsSinceEpoch,
      createdAtMs: 0,
      category: category,
      tags: tags,
      place: place,
      description: description,
      favorite: favorite,
      lat: lat,
      lon: lon,
    );

void main() {
  test('recent sorts by moment, newest first', () {
    final list = [
      mk('a', DateTime(2024, 1, 1)),
      mk('b', DateTime(2024, 3, 1)),
      mk('c', DateTime(2024, 2, 1)),
    ];
    expect(MemoryQueries.recent(list).map((m) => m.id).toList(), ['b', 'c', 'a']);
  });

  test('onThisDay returns prior-year same month+day, excludes this year', () {
    final now = DateTime(2024, 6, 15, 10);
    final list = [
      mk('thisyear', DateTime(2024, 6, 15)), // excluded (same year)
      mk('lastyear', DateTime(2023, 6, 15)), // included
      mk('twoyears', DateTime(2022, 6, 15)), // included
      mk('otherday', DateTime(2023, 6, 14)), // excluded (different day)
    ];
    final ids = MemoryQueries.onThisDay(list, now).map((m) => m.id).toSet();
    expect(ids, {'lastyear', 'twoyears'});
  });

  test('onThisDay handles Feb 29 without crashing', () {
    final now = DateTime(2024, 2, 29, 9);
    final list = [mk('leap', DateTime(2020, 2, 29))];
    expect(MemoryQueries.onThisDay(list, now).map((m) => m.id), ['leap']);
  });

  test('search matches title, description, category, tag and place', () {
    final list = [
      mk('t', DateTime(2024, 1, 1), title: 'Beach day'),
      mk('d', DateTime(2024, 1, 1), description: 'Great ramen'),
      mk('c', DateTime(2024, 1, 1), category: 'travel'),
      mk('g', DateTime(2024, 1, 1), tags: ['sunset']),
      mk('p', DateTime(2024, 1, 1), place: 'Cox Bazar'),
    ];
    expect(MemoryQueries.search(list, 'beach').map((m) => m.id), ['t']);
    expect(MemoryQueries.search(list, 'RAMEN').map((m) => m.id), ['d']);
    expect(MemoryQueries.search(list, 'travel').map((m) => m.id), ['c']);
    expect(MemoryQueries.search(list, 'sunset').map((m) => m.id), ['g']);
    expect(MemoryQueries.search(list, 'cox').map((m) => m.id), ['p']);
    expect(MemoryQueries.search(list, '   ').length, 5); // blank → all
  });

  test('byCategory, favorites, withLocation, onDay, tagsOf', () {
    final list = [
      mk('f1', DateTime(2024, 5, 2), category: 'food', favorite: true, tags: ['yum']),
      mk('t1', DateTime(2024, 5, 2), category: 'travel', lat: 1, lon: 2, tags: ['yum', 'trip']),
      mk('o1', DateTime(2024, 6, 2), category: 'food'),
    ];
    expect(MemoryQueries.byCategory(list, 'food').map((m) => m.id).toSet(), {'f1', 'o1'});
    expect(MemoryQueries.favorites(list).map((m) => m.id), ['f1']);
    expect(MemoryQueries.withLocation(list).map((m) => m.id), ['t1']);
    expect(MemoryQueries.onDay(list, DateTime(2024, 5, 2)).map((m) => m.id).toSet(), {'f1', 't1'});
    expect(MemoryQueries.tagsOf(list), ['trip', 'yum']);
  });
}
