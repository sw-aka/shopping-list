import 'dart:math';

import 'package:flutter/material.dart';

import '../models/app_state.dart';
import '../models/shopping_item.dart';
import '../theme.dart';

EdgeInsets _sheetPadding(BuildContext context) => EdgeInsets.fromLTRB(
    16,
    0,
    16,
    16 +
        max(MediaQuery.viewInsetsOf(context).bottom,
            MediaQuery.viewPaddingOf(context).bottom));

Future<void> showAddSheet(BuildContext context, AppState state) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddSheet(state: state),
    );

class _AddSheet extends StatefulWidget {
  const _AddSheet({required this.state});

  final AppState state;

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _added;

  void _submit() {
    final names = widget.state.add(_controller.text);
    _controller.clear();
    // Keep the sheet open for the next item.
    _focus.requestFocus();
    if (names.isEmpty) return;
    setState(() => _added = names.length == 1
        ? 'Added ${names.single}'
        : 'Added ${names.length} items');
  }

  @override
  void dispose() {
    final state = widget.state;
    final left = _controller.text;
    WidgetsBinding.instance.addPostFrameCallback((_) => state.add(left));
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: _sheetPadding(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: true,
                  minLines: 1,
                  maxLines: 4,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(hintText: 'Add item'),
                  onEditingComplete: _submit,
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filled(
                icon: const Icon(Icons.add),
                tooltip: 'Add item',
                onPressed: _submit,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Semantics(
              liveRegion: _added != null,
              child: Text(
                _added ?? 'Paste a list to add one item per line.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> showEditSheet(
    BuildContext context, AppState state, ShoppingItem item) async {
  final remove = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _EditSheet(state: state, item: item),
  );
  return remove ?? false;
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.state, required this.item});

  final AppState state;
  final ShoppingItem item;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _controller = TextEditingController(text: widget.item.name)
    ..selection =
        TextSelection.collapsed(offset: widget.item.name.length);

  void _save() {
    final name = _controller.text.replaceAll('\n', ' ').trim();
    if (name.isEmpty) return;
    widget.state.rename(widget.item.id, name);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: _sheetPadding(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 1,
            maxLines: 4,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Edit item',
              border: UnderlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            ),
            onEditingComplete: _save,
          ),
          const SizedBox(height: 16),
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.end,
            overflowSpacing: 8,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove'),
              ),
              ValueListenableBuilder(
                valueListenable: _controller,
                builder: (context, value, _) => FilledButton(
                  onPressed: value.text.trim().isEmpty ? null : _save,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showAppearanceSheet(BuildContext context, AppState state) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ListenableBuilder(
        listenable: state,
        builder: (context, _) => _AppearanceSheet(state: state),
      ),
    );

class _AppearanceSheet extends StatelessWidget {
  const _AppearanceSheet({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final large = MediaQuery.textScalerOf(context).scale(14) > 20;
    return SingleChildScrollView(
      padding: _sheetPadding(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Appearance', style: text.titleLarge),
          const SizedBox(height: 16),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            expandedInsets: EdgeInsets.zero,
            segments: [
              ButtonSegment(
                  value: ThemeMode.system,
                  label: const Text('Auto'),
                  icon: large ? null : const Icon(Icons.brightness_auto)),
              ButtonSegment(
                  value: ThemeMode.light,
                  label: const Text('Light'),
                  icon: large ? null : const Icon(Icons.light_mode)),
              ButtonSegment(
                  value: ThemeMode.dark,
                  label: const Text('Dark'),
                  icon: large ? null : const Icon(Icons.dark_mode)),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (selection) =>
                state.setThemeMode(selection.first),
          ),
          const SizedBox(height: 24),
          Text('Colour: ${state.palette.name}', style: text.titleMedium),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) => Wrap(
              spacing: ((box.maxWidth - 6 * 48) / 5).floor().clamp(0, 16) * 1.0,
              runSpacing: 8,
              children: [
                for (var i = 0; i < appPalettes.length; i++)
                  _PaletteDot(
                    palette: appPalettes[i],
                    selected: i == state.paletteIndex,
                    onTap: () => state.setPalette(i),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaletteDot extends StatelessWidget {
  const _PaletteDot({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: palette.name,
      button: true,
      selected: selected,
      child: Tooltip(
        message: palette.name,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? scheme.onSurface : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration:
                  BoxDecoration(color: palette.seed, shape: BoxShape.circle),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
