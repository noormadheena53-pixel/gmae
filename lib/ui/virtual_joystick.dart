import 'package:flutter/material.dart';

class VirtualJoystick extends StatefulWidget {
  final void Function(double x, double y) onChanged;

  const VirtualJoystick({super.key, required this.onChanged});

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  Offset _knobOffset = Offset.zero;
  static const double _maxRadius = 42.0;

  void _updateOffset(Offset localPos) {
    const center = Offset(58, 58);
    final delta = localPos - center;
    final dist = delta.distance;
    final clamped = dist > _maxRadius
        ? Offset(
            delta.dx / dist * _maxRadius,
            delta.dy / dist * _maxRadius,
          )
        : delta;

    setState(() => _knobOffset = clamped);
    widget.onChanged(
      clamped.dx / _maxRadius,
      clamped.dy / _maxRadius,
    );
  }

  void _reset() {
    setState(() => _knobOffset = Offset.zero);
    widget.onChanged(0, 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (d) => _updateOffset(d.localPosition),
      onPanUpdate: (d) => _updateOffset(d.localPosition),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: Container(
        width: 116,
        height: 116,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withOpacity(0.32),
          border: Border.all(color: Colors.white30, width: 2),
        ),
        child: Center(
          child: Transform.translate(
            offset: _knobOffset,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.75),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
