import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../models/app_state.dart';
import '../models/shopping_item.dart';
import '../services/store.dart';
import '../widgets/item_row.dart';
import '../widgets/move_animation.dart';
import 'sheets.dart';

const _maxListWidth = 640.0;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _moves = MoveTracker();

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      // The widget may have edited the list while we were backgrounded.
      state.load();
    }
  }

  void _add() => showAddSheet(context, state);

  Future<void> _edit(ShoppingItem item) async {
    if (!await showEditSheet(context, state, item)) return;
    _moves.capture();
    _remove(item);
  }

  void _share() => Store().share(shareText(state.items));

  void _remove(ShoppingItem item) {
    state.remove(item.id);
    _offerUndo('Removed ${item.name}');
  }

  void _clearDone() {
    final done = state.done;
    state.clearDone();
    _offerUndo(done.length == 1
        ? 'Removed ${done.single.name}'
        : 'Removed ${done.length} items');
  }

  void _offerUndo(String message) {
    if (!mounted) return;
    final accessible = MediaQuery.accessibleNavigationOf(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
        width: min(MediaQuery.sizeOf(context).width - 32, 608),
        duration: const Duration(seconds: 6),
        persist: accessible,
        showCloseIcon: accessible,
        action: SnackBarAction(label: 'Undo', onPressed: _undoRemove),
      ));
  }

  void _undoRemove() {
    _moves.capture();
    state.undoRemove();
  }

  void _undoTick() {
    _moves.capture();
    final name = state.undoTick();
    if (name == null) return;
    SemanticsService.sendAnnouncement(
        View.of(context), 'Unticked $name', Directionality.of(context));
  }

  Widget _row(ShoppingItem item, {int? dragIndex}) => ItemRow(
        key: ValueKey(item.id),
        item: item,
        moves: _moves,
        dragIndex: dragIndex,
        onToggle: () {
          HapticFeedback.selectionClick();
          _moves.capture();
          state.toggle(item.id);
        },
        onEdit: () => _edit(item),
        onRemove: () => _remove(item),
      );

  Widget _list(double margin) {
    final active = state.active;
    final done = state.done;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(margin, 4, margin, 0),
          sliver: active.isEmpty
              ? const SliverToBoxAdapter(child: _AllDone())
              : SliverReorderableList(
                  itemCount: active.length,
                  onReorderItem: state.reorder,
                  proxyDecorator: (child, index, animation) =>
                      Material(elevation: 4, child: child),
                  itemBuilder: (context, index) =>
                      _row(active[index], dragIndex: index),
                ),
        ),
        if (done.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: margin),
            sliver: SliverMainAxisGroup(slivers: [
              SliverToBoxAdapter(
                child: _DoneHeader(count: done.length, onClear: _clearDone),
              ),
              SliverList.builder(
                itemCount: done.length,
                itemBuilder: (context, index) => _row(done[index]),
              ),
            ]),
          ),
        SliverPadding(
          padding: EdgeInsets.only(
              bottom: 96 + MediaQuery.viewPaddingOf(context).bottom),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        final empty = state.items.isEmpty;
        final left = state.items.length - state.doneCount;
        final ticked = state.lastTicked?.name;
        final status = [
          if (left > 0) '$left left',
          if (ticked != null) left > 0 ? 'ticked $ticked' : 'Ticked $ticked',
        ].join(', ');
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
        final margin =
            max(0.0, (MediaQuery.sizeOf(context).width - _maxListWidth) / 2);
        return Scaffold(
          appBar: AppBar(
            toolbarHeight:
                MediaQuery.textScalerOf(context).scale(10) > 11 ? 76 : 64,
            title: Padding(
              padding: EdgeInsetsDirectional.only(start: margin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: const Text('Shopping')),
                  if (status.isNotEmpty)
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            actionsPadding: EdgeInsets.symmetric(horizontal: margin),
            actions: [
              if (ticked != null)
                IconButton(
                  icon: const Icon(Icons.undo),
                  tooltip: 'Undo ticking $ticked',
                  onPressed: _undoTick,
                ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'Share list',
                onPressed: empty ? null : _share,
              ),
              IconButton(
                icon: const Icon(Icons.palette_outlined),
                tooltip: 'Appearance',
                onPressed: () => showAppearanceSheet(context, state),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            child: empty ? const _EmptyState() : _list(margin),
          ),
          floatingActionButton: Padding(
            padding: EdgeInsetsDirectional.only(end: margin),
            child: FloatingActionButton.extended(
              onPressed: _add,
              isExtended: !largeText,
              tooltip: largeText ? 'Add item' : null,
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
            ),
          ),
        );
      },
    );
  }
}

class _DoneHeader extends StatelessWidget {
  const _DoneHeader({required this.count, required this.onClear});

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                'Done ($count)',
                style: theme.textTheme.titleSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
          TextButton(
            onPressed: onClear,
            child: const Text('Remove all',
                semanticsLabel: 'Remove all done items'),
          ),
        ],
      ),
    );
  }
}

class _AllDone extends StatelessWidget {
  const _AllDone();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        'All ticked off',
        style: theme.textTheme.titleMedium
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_basket_outlined, size: 72, color: scheme.outline),
            const SizedBox(height: 16),
            Text('Nothing to buy yet',
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 8),
            Text(
              'Tap an item to tick it off, hold it to edit, '
              'swipe it left to remove it.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Text(
              'You can also add the widget to your home screen.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
