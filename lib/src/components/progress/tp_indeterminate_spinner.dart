import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Angular size (radians) of each of the two symmetric gaps in the app's
/// buffering ring (~25° each). The ring is drawn as two opposing arcs.
const double tpHollowLoaderGap = 0.44;

/// Circular indeterminate spinner that paints on animation ticks without
/// rebuilding widgets.
///
/// Material [CircularProgressIndicator] drives its arc through
/// [AnimatedBuilder], which floods DevTools widget-rebuild counts on long-lived
/// chat chrome. This widget listens via [CustomPainter.repaint] instead.
class TpIndeterminateSpinner extends StatefulWidget {
  const TpIndeterminateSpinner({
    super.key,
    this.size = 16,
    this.strokeWidth = 2,
    this.sweep = 1.4 * math.pi,
    this.symmetricGap,
    this.color,
  });

  final double size;
  final double strokeWidth;

  /// Arc length in radians for the single-arc spinner. The default draws a
  /// ~252° arc.
  final double sweep;

  /// When set, draw two opposing arcs (180° apart) separated by this many
  /// radians of gap on each side, instead of a single [sweep] arc. The two
  /// gaps stay symmetric as the spinner rotates.
  final double? symmetricGap;

  /// Defaults to [ColorScheme.primary] when null.
  final Color? color;

  @override
  State<TpIndeterminateSpinner> createState() => _TpIndeterminateSpinnerState();
}

class _TpIndeterminateSpinnerState extends State<TpIndeterminateSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _TpIndeterminateSpinnerPainter(
            animation: _controller,
            color: color,
            strokeWidth: widget.strokeWidth,
            sweep: widget.sweep,
            symmetricGap: widget.symmetricGap,
          ),
        ),
      ),
    );
  }
}

class _TpIndeterminateSpinnerPainter extends CustomPainter {
  _TpIndeterminateSpinnerPainter({
    required this.animation,
    required this.color,
    required this.strokeWidth,
    required this.sweep,
    required this.symmetricGap,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;
  final double strokeWidth;
  final double sweep;
  final double? symmetricGap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    final inset = strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );
    final start = animation.value * 2 * math.pi - math.pi / 2;
    if (symmetricGap != null) {
      // Two equal arcs 180° apart, leaving a symmetric gap on each side.
      final arc = math.pi - symmetricGap!;
      canvas.drawArc(rect, start, arc, false, paint);
      canvas.drawArc(rect, start + math.pi, arc, false, paint);
    } else {
      canvas.drawArc(rect, start, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_TpIndeterminateSpinnerPainter old) =>
      old.animation != animation ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.sweep != sweep ||
      old.symmetricGap != symmetricGap;
}
