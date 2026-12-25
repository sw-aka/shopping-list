import 'dart:convert';

class ShoppingItem {
  ShoppingItem({required this.id, required this.name, this.done = false, this.at});

  final String id;
  final String name;
  final bool done;

  final int? at;

  ShoppingItem rename(String name) =>
      ShoppingItem(id: id, name: name, done: done, at: at);

  ShoppingItem tick(int at) =>
      ShoppingItem(id: id, name: name, done: true, at: at);

  ShoppingItem untick() => ShoppingItem(id: id, name: name);

  Map<String, Object?> toJson() =>
      {'id': id, 'name': name, 'done': done, 'at': ?at};

  factory ShoppingItem.fromJson(Map<String, Object?> json) => ShoppingItem(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        done: json['done'] == true,
        at: switch (json['at']) { final int at => at, _ => null },
      );

  static List<ShoppingItem> listFromJsonString(String? source) {
    if (source == null || source.isEmpty) return const [];
    try {
      final decoded = jsonDecode(source);
      final items = (decoded is Map ? decoded['items'] : decoded) as List?;
      if (items == null) return const [];
      return items
          .whereType<Map>()
          .map((e) => ShoppingItem.fromJson(e.cast<String, Object?>()))
          .where((e) => e.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String listToJsonString(List<ShoppingItem> items) =>
      jsonEncode({'items': [for (final i in items) i.toJson()]});
}

const shareTitle = 'Shopping list';

final _bullet = RegExp(r'^(?:[☐☑☒✓✔•●▪◦*\u2013-]|\[[ xX]?\]|\d{1,3}[.)])\s+');

List<String> parseNames(String text) {
  final lines = [for (final line in text.split(RegExp(r'[\r\n]+'))) line.trim()]
    ..removeWhere((line) => line.isEmpty);
  if (lines.length > 1 && lines.first == shareTitle) lines.removeAt(0);
  return [
    for (final line in lines)
      if (line.replaceFirst(_bullet, '').trim() case final name
          when name.isNotEmpty)
        name
  ];
}

/// Formats the list for sharing with checked and unchecked boxes.
String shareText(List<ShoppingItem> items, {String title = shareTitle}) {
  final buffer = StringBuffer(title)..write('\n');
  for (final item in items) {
    buffer.write('\n${item.done ? '☑' : '☐'} ${item.name}');
  }
  return buffer.toString();
}
