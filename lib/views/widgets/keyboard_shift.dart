import 'dart:math';

import 'package:flutter/material.dart';

import '../../utils/utils.dart';

class KeyboardShift extends StatefulWidget {
  const KeyboardShift({super.key, required this.child});

  final Widget child;

  @override
  State<KeyboardShift> createState() => _KeyboardShiftState();
}

class _KeyboardShiftState extends State<KeyboardShift> {
  final _contentKey = GlobalKey();
  double _inset = 0;
  double _shift = 0;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_schedule);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _inset = MediaQuery.viewInsetsOf(context).bottom;
    _schedule();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_schedule);
    super.dispose();
  }

  void _schedule() {
    if (_scheduled) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) {
        _update();
      }
    });
  }

  void _update() {
    final field = _inset > 0 ? _focusedField() : null;
    final shift = field == null ? 0.0 : _shiftFor(field);

    if ((shift - _shift).abs() > 0.5) {
      setState(() => _shift = shift);
    }
    if (field != null) {
      _schedule();
    }
  }

  RenderBox? _focusedField() {
    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus == null ||
        !focus.mounted ||
        focus.findAncestorStateOfType<_KeyboardShiftState>() != this) {
      return null;
    }

    RenderObject? field;
    focus.visitAncestorElements((element) {
      if (element.widget is TextField) {
        field = element.findRenderObject();
        return false;
      }
      return true;
    });

    final box = field;
    return box is RenderBox && box.hasSize ? box : null;
  }

  double _shiftFor(RenderBox field) {
    final content = _contentKey.currentContext!.findRenderObject()!;
    final area = context.findRenderObject()! as RenderBox;
    final rect = MatrixUtils.transformRect(
      field.getTransformTo(content),
      Offset.zero & field.size,
    );
    final areaBottom = area.localToGlobal(Offset(0, area.size.height)).dy;
    final below = MediaQuery.sizeOf(context).height - areaBottom;
    final visibleHeight = area.size.height - max(0, _inset - below);
    final hidden = rect.bottom + kDefaultPadding / 2 - visibleHeight;

    return hidden.clamp(0.0, max(0.0, rect.top)).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _shift),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (_, shift, child) => ClipRect(
        clipper: const _TopClipper(),
        clipBehavior: shift > 0 ? Clip.hardEdge : Clip.none,
        child: Transform.translate(
          offset: Offset(0, -shift),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: _contentKey, child: widget.child),
    );
  }
}

class _TopClipper extends CustomClipper<Rect> {
  const _TopClipper();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
        -size.width,
        0,
        size.width * 2,
        size.height * 2,
      );

  @override
  bool shouldReclip(_TopClipper oldClipper) => false;
}
