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

  Set<String> _lastRemoved = const {};
  List<ShoppingItem>? _beforeRemove;

  static const _undoLimit = 3;
  List<String> _undoIds = const [];

  Future<void>? _loading;

  final _pending = <VoidCallback>[];

  Future<void> load() =>
      _loading ??= _load().whenComplete(() => _loading = null);

  Future<void> _load() async {
    final before = (themeMode, paletteIndex);
    try {
      final list = await _store.loadList();
      final undo = await _store.loadUndo();
      final theme = await _store.loadTheme();
      _items = _sorted(ShoppingItem.listFromJsonString(list));
      _undoIds = undo;
      if (theme != null && before == (themeMode, paletteIndex)) {
        themeMode = switch (theme['mode']) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        paletteIndex = (theme['palette'] as int? ?? 0) % appPalettes.length;
        if (theme['widgetReady'] == false) _persistTheme();
      }
      for (final change in _pending) {
        change();
      }
    } finally {
      if (_pending.isNotEmpty) _persist();
      _pending.clear();
      notifyListeners();
    }
  }

  void _edit(VoidCallback change) {
    change();
    if (_loading == null) {
      _persist();
    } else {
      _pending.add(change);
    }
    notifyListeners();
  }

  void _persist() {
    _store.saveUndo(_undoIds);
    _store.saveList(ShoppingItem.listToJsonString(_items));
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_nextId++}';

  static List<ShoppingItem> _sorted(List<ShoppingItem> list) => [
        ...list.where((i) => !i.done),
        ...list.where((i) => i.done),
      ];

  List<String> add(String text) {
    final names = parseNames(text);
    if (names.isEmpty) return names;
    final added = [
      for (final name in names) ShoppingItem(id: _newId(), name: name)
    ];
    _edit(() => _items = [...active, ...added, ...done]);
    return names;
  }

  void toggle(String id) {
    final item = _items.where((i) => i.id == id).firstOrNull;
    if (item == null) return;
    final tick = !item.done;
    _edit(() {
      final index = _items.indexWhere((i) => i.id == id && i.done != tick);
      if (index < 0) return;
      tick ? _tick(index) : _untick(index);
      _undoIds = [if (tick) id, ..._undoIds.where((i) => i != id)]
          .take(_undoLimit)
          .toList();
    });
  }

  void _tick(int index) {
    final item = _items[index].tick(index);
    _items = [...active.where((i) => i.id != item.id), item, ...done];
  }

  void _untick(int index) {
    final active = this.active;
    final item = _items[index];
    final done = [...this.done]..removeWhere((i) => i.id == item.id);
    var at = item.at;
    if (at != null) {
      for (var i = index - active.length - 1; i >= 0; i--) {
        final later = done[i].at;
        if (later == null) continue;
        if (later < at!) {
          at--;
        } else {
          done[i] = done[i].tick(later + 1);
        }
      }
    }
    active.insert(
        (at ?? active.length).clamp(0, active.length), item.untick());
    _items = [...active, ...done];
  }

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
    _edit(() => _items = [
          for (final i in _items) i.id == id ? i.rename(trimmed) : i
        ]);
  }

  static List<ShoppingItem> _unticked(List<ShoppingItem> list) {
    final all = [...list.where((i) => !i.done)];
    for (final item in list.where((i) => i.done)) {
      all.insert((item.at ?? all.length).clamp(0, all.length), item);
    }
    return all;
  }

  static List<ShoppingItem> _ticked(
      List<ShoppingItem> all, List<ShoppingItem> done) {
    final active = [...all];
    final ticked = [...done];
    for (var i = done.length - 1; i >= 0; i--) {
      final at = active.indexOf(done[i]);
      active.removeAt(at);
      if (done[i].at != null) ticked[i] = done[i].tick(at);
    }
    return [...active, ...ticked];
  }

  void _remove(Set<String> ids) {
    if (!_items.any((i) => ids.contains(i.id))) return;
    _lastRemoved = ids;
    _beforeRemove = _items;
    _edit(() => _items = _ticked(
          _unticked(_items)..removeWhere((i) => ids.contains(i.id)),
          done..removeWhere((i) => ids.contains(i.id)),
        ));
  }

  void remove(String id) => _remove({id});

  void clearDone() => _remove({for (final i in done) i.id});

  void undoRemove() {
    final before = _beforeRemove;
    if (before == null) return;
    final removed = _lastRemoved;
    _beforeRemove = null;
    _edit(() {
      final missing = removed.difference({for (final i in _items) i.id});
      final all = _unticked(_items);
      final oldestFirst = [...done.reversed];
      _putBack(missing, _unticked(before), all);
      _putBack(missing, [...before.reversed.where((i) => i.done)], oldestFirst);
      _items = _ticked(all, [...oldestFirst.reversed]);
    });
  }

  static void _putBack(Set<String> missing, List<ShoppingItem> before,
      List<ShoppingItem> list) {
    for (final (index, item) in before.indexed) {
      if (!missing.contains(item.id)) continue;
      var at = 0;
      for (var i = index - 1; i >= 0 && at == 0; i--) {
        at = list.lastIndexWhere((other) => other.id == before[i].id) + 1;
      }
      list.insert(at, item);
    }
  }

  void reorder(int oldIndex, int newIndex) {
    final id = _items[oldIndex].id;
    _edit(() {
      final active = this.active;
      final from = active.indexWhere((i) => i.id == id);
      if (from < 0) return;
      final item = active.removeAt(from);
      active.insert(newIndex.clamp(0, active.length), item);
      _items = [...active, ...done];
    });
  }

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
