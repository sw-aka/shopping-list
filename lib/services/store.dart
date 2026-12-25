import 'package:flutter/services.dart';

/// Native storage shared with the home-screen widget.
class Store {
  static const _channel = MethodChannel('shopping_list/store');

  Future<String?> loadList() async =>
      await _channel.invokeMethod<String>('loadList');

  /// Saving also refreshes the home-screen widgets.
  Future<void> saveList(String json) =>
      _channel.invokeMethod('saveList', {'json': json});

  /// Keys are mode (system|light|dark) and palette (int).
  Future<Map<Object?, Object?>?> loadTheme() async =>
      await _channel.invokeMethod<Map<Object?, Object?>>('loadTheme');

  Future<void> saveTheme(
          {required String mode,
          required int palette,
          required int accentArgb,
          required int accentDarkArgb}) =>
      _channel.invokeMethod('saveTheme', {
        'mode': mode,
        'palette': palette,
        'accent': accentArgb,
        'accentDark': accentDarkArgb,
      });

  Future<List<String>> loadUndo() async =>
      await _channel.invokeListMethod<String>('loadUndo') ?? const [];

  Future<void> saveUndo(List<String> ids) =>
      _channel.invokeMethod('saveUndo', {'ids': ids});

  Future<void> share(String text) =>
      _channel.invokeMethod('share', {'text': text});

  /// Returns and clears a pending launch_action intent extra.
  Future<String?> takeLaunchAction() async =>
      await _channel.invokeMethod<String>('takeLaunchAction');
}
