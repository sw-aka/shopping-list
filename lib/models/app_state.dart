import 'package:flutter/material.dart';

import '../services/store.dart';
import '../theme.dart';
import 'shopping_item.dart';

/// List and theme state shared with the home-screen widget through [Store].
class AppState extends ChangeNotifier {
  AppState(this._store);

  final Store _store;

  List<ShoppingItem> _items = [];
  List<ShoppingItem> get items => List.unmodifiable(_items);

  ThemeMode themeMode = ThemeMode.system;
  int paletteIndex = 0;
  AppPalette get palette => appPalettes[paletteIndex % appPalettes.length];

  int _nextId = 0;
  int _edits = 0;

  List<(ShoppingItem, int)> _lastRemoved = const [];

  Future<void> load() async {
    int edits;
    List<ShoppingItem> loaded;
    do {
      edits = _edits;
      loaded = ShoppingItem.listFromJsonString(await _store.loadList());
      _undoIds = await _store.loadUndo();
    } while (edits != _edits);
    _items = [
      ...loaded.where((i) => !i.done),
      ...loaded.where((i) => i.done),
    ];
    final theme = await _store.loadTheme();
    if (theme != null) {
      themeMode = switch (theme['mode']) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      paletteIndex = (theme['palette'] as int? ?? 0) % appPalettes.length;
      if (theme['widgetReady'] == false) _persistTheme();
    }
    notifyListeners();
  }

  Future<void> _persist() {
    _edits++;
    return _store.saveList(ShoppingItem.listToJsonString(_items));
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_nextId++}';

  void _insertActive(List<ShoppingItem> list, ShoppingItem item, [int? at]) {
    final activeCount = list.where((i) => !i.done).length;
    list.insert((at ?? activeCount).clamp(0, activeCount), item);
    _items = list;
  }

  List<String> add(String text) {
    final names = parseNames(text);
    if (names.isEmpty) return names;
    for (final name in names) {
      _insertActive([..._items], ShoppingItem(id: _newId(), name: name));
    }
    _persist();
    notifyListeners();
    return names;
  }

  void toggle(String id) {
    final index = _items.indexWhere((i) => i.id == id);
    if (index < 0) return;
    final list = [..._items];
    final item = list.removeAt(index);
    if (item.done) {
      _insertActive(list, item.untick(), item.at);
    } else {
      _insertActive(list, item.tick(index));
    }
    _undoIds = [if (!item.done) id, ..._undoIds.where((i) => i != id)];
    _store.saveUndo(_undoIds);
    _persist();
    notifyListeners();
  }

  List<String> _undoIds = const [];

  String? get _lastTicked => _undoIds
      .where((id) => _items.any((i) => i.id == id && i.done))
      .firstOrNull;

  bool get canUndoTick => _lastTicked != null;

  String? undoTick() {
    final id = _lastTicked;
    if (id == null) return null;
    toggle(id);
    return _items.firstWhere((i) => i.id == id).name;
  }

  void rename(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _items = [
      for (final i in _items) i.id == id ? i.rename(trimmed) : i
    ];
    _persist();
    notifyListeners();
  }

  void _removeWhere(bool Function(ShoppingItem) test) {
    final removed = [
      for (final (index, item) in _items.indexed)
        if (test(item)) (item, index)
    ];
    if (removed.isEmpty) return;
    _lastRemoved = removed;
    _items = [for (final i in _items) if (!test(i)) i];
    _persist();
    notifyListeners();
  }

  void remove(String id) => _removeWhere((i) => i.id == id);

  void undoRemove() {
    if (_lastRemoved.isEmpty) return;
    final list = [..._items];
    for (final (item, index) in _lastRemoved) {
      list.insert(index.clamp(0, list.length), item);
    }
    _lastRemoved = const [];
    _items = list;
    _persist();
    notifyListeners();
  }

  /// [newIndex] is the destination after removal (onReorderItem semantics).
  void reorder(int oldIndex, int newIndex) {
    final list = [..._items];
    list.insert(newIndex, list.removeAt(oldIndex));
    _items = list;
    _persist();
    notifyListeners();
  }

  void clearDone() => _removeWhere((i) => i.done);

  List<ShoppingItem> get active => [for (final i in _items) if (!i.done) i];
  List<ShoppingItem> get done => [for (final i in _items) if (i.done) i];

  int get doneCount => _items.where((i) => i.done).length;

  Future<void> setThemeMode(ThemeMode mode) {
    themeMode = mode;
    notifyListeners();
    return _persistTheme();
  }

  Future<void> setPalette(int index) {
    paletteIndex = index % appPalettes.length;
    notifyListeners();
    return _persistTheme();
  }

  Future<void> _persistTheme() {
    int accent(Brightness brightness) =>
        ColorScheme.fromSeed(seedColor: palette.seed, brightness: brightness)
            .primary
            .toARGB32();
    return _store.saveTheme(
      mode: switch (themeMode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
      palette: paletteIndex,
      accentArgb: accent(Brightness.light),
      accentDarkArgb: accent(Brightness.dark),
    );
  }
}
