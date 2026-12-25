import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class MoveTracker {
  final _rows = <_RenderMove>{};
  Map<String, double> _tops = const {};

  void capture() {
    _tops = {
      for (final row in _rows)
        if (row.attached && row.hasSize) row.id: row.visibleTop
    };
    for (final row in _rows) {
      row.markNeedsPaint();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tops = const {};
      for (final row in _rows.toList()) {
        row.start();
      }
    });
  }
}

class MoveAnimated extends StatefulWidget {
  const MoveAnimated({
    super.key,
    required this.id,
    required this.tracker,
    required this.child,
  });

  final String id;
  final MoveTracker tracker;
  final Widget child;

  @override
  State<MoveAnimated> createState() => _MoveAnimatedState();
}

class _MoveAnimatedState extends State<MoveAnimated>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Move(
        id: widget.id,
        tracker: widget.tracker,
        controller: _controller,
        enabled: !MediaQuery.disableAnimationsOf(context),
        child: widget.child,
      );
}

class _Move extends SingleChildRenderObjectWidget {
  const _Move({
    required this.id,
    required this.tracker,
    required this.controller,
    required this.enabled,
    required super.child,
  });

  final String id;
  final MoveTracker tracker;
  final AnimationController controller;
  final bool enabled;

  @override
  _RenderMove createRenderObject(BuildContext context) =>
      _RenderMove(id, tracker, controller, enabled);

  @override
  void updateRenderObject(BuildContext context, _RenderMove renderObject) {
    renderObject
      ..id = id
      ..enabled = enabled;
  }
}

class _RenderMove extends RenderProxyBox {
  _RenderMove(this.id, this.tracker, this.controller, this.enabled);

  String id;
  final MoveTracker tracker;
  final AnimationController controller;
  bool enabled;

  double _from = 0;
  bool _starting = false;

  bool get _moving => _starting || controller.isAnimating;

  Offset get _shift => _starting
      ? Offset(0, _from)
      : Offset(
          0, _from * (1 - Curves.easeOutCubic.transform(controller.value)));

  double get visibleTop => localToGlobal(_shift).dy;

  void start() {
    if (!_starting) return;
    _starting = false;
    controller.forward(from: 0);
  }

  void _onTick() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    tracker._rows.add(this);
    controller.addListener(_onTick);
  }

  @override
  void detach() {
    tracker._rows.remove(this);
    controller.removeListener(_onTick);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final previous = enabled ? tracker._tops[id] : null;
    if (previous != null) {
      final distance = previous - localToGlobal(Offset.zero).dy;
      if (distance.abs() >= 1) {
        _from = distance;
        _starting = true;
      } else {
        _from = 0;
      }
    }
    super.paint(context, offset + _shift);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
    super.applyPaintTransform(child, transform);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !_moving && super.hitTest(result, position: position);
}
