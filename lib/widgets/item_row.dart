import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../models/shopping_item.dart';
import 'move_animation.dart';

class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.item,
    required this.moves,
    required this.onToggle,
    required this.onEdit,
    required this.onRemove,
    this.dragIndex,
  });

  final ShoppingItem item;
  final MoveTracker moves;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final int? dragIndex;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dragIndex = this.dragIndex;
    return MoveAnimated(
      id: item.id,
      tracker: moves,
      child: Dismissible(
        key: ValueKey('dismiss-${item.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onRemove(),
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsetsDirectional.only(end: 24),
          color: scheme.errorContainer,
          child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
        ),
        child: MergeSemantics(
          child: Semantics(
            customSemanticsActions: {
              const CustomSemanticsAction(label: 'Edit'): onEdit,
              const CustomSemanticsAction(label: 'Remove'): onRemove,
            },
            child: ListTile(
              onTap: onToggle,
              onLongPress: onEdit,
              contentPadding: const EdgeInsetsDirectional.only(start: 1),
              leading: Checkbox(
                value: item.done,
                onChanged: (_) => onToggle(),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              horizontalTitleGap: 8,
              title: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 150),
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      decoration: item.done
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: item.done
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                    ),
                child: Text(item.name),
              ),
              trailing: dragIndex == null
                  ? const SizedBox(width: 48)
                  : ReorderableDragStartListener(
                      index: dragIndex,
                      child: ExcludeSemantics(
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child:
                              Icon(Icons.drag_handle, color: scheme.outline),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
