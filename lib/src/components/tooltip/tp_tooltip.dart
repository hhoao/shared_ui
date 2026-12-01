import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// A lightweight hover tooltip that shows [message] in an overlay bubble.
///
/// Unlike Material's [Tooltip], it uses neither a global pointer route nor a
/// ticker, so it is safe inside a [ReorderableListView]: when the list reparents
/// a row via its internal `GlobalKey`, there is no `RawTooltip` lifecycle to
/// trip the "SingleTickerProviderStateMixin … multiple tickers" assertion.
///
/// Prefer [TpTooltip] for hover-only list rows; keep Material [Tooltip] for
/// focus/long-press and accessibility-driven tips.
/// Where [TpTooltip] renders relative to its target.
enum TpTooltipPlacement {
  /// Under the target, left-aligned (default).
  below,

  /// Beside the target, vertically centered — for menu rows whose bubble
  /// would otherwise cover the list.
  right,
}

class TpTooltip extends StatefulWidget {
  const TpTooltip({
    required this.message,
    required this.child,
    this.placement = TpTooltipPlacement.below,
    this.waitDuration = const Duration(milliseconds: 500),
    this.maxWidth = 320,
    super.key,
  });

  final String message;
  final Widget child;
  final TpTooltipPlacement placement;
  final Duration waitDuration;
  final double maxWidth;

  @override
  State<TpTooltip> createState() => _TpTooltipState();
}

class _TpTooltipState extends State<TpTooltip> {
  final LayerLink _link = LayerLink();
  final OverlayPortalController _controller = OverlayPortalController();
  Timer? _showTimer;

  void _scheduleShow() {
    if (widget.message.isEmpty) return;
    _showTimer?.cancel();
    _showTimer = Timer(widget.waitDuration, () {
      if (mounted && !_controller.isShowing) _controller.show();
    });
  }

  void _hide() {
    _showTimer?.cancel();
    _showTimer = null;
    if (_controller.isShowing) _controller.hide();
  }

  @override
  void dispose() {
    _showTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.message.isEmpty) return widget.child;
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _controller,
        overlayChildBuilder: _buildOverlay,
        child: MouseRegion(
          onEnter: (_) => _scheduleShow(),
          onExit: (_) => _hide(),
          child: widget.child,
        ),
      ),
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final tooltipTheme = Theme.of(context).tooltipTheme;
    final onRight = widget.placement == TpTooltipPlacement.right;
    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        child: Container(
          padding: tooltipTheme.padding,
          decoration: tooltipTheme.decoration,
          child: Text(widget.message, style: tooltipTheme.textStyle),
        ),
      ),
    );
    return IgnorePointer(
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: onRight ? Alignment.centerRight : Alignment.bottomLeft,
        followerAnchor: onRight ? Alignment.centerLeft : Alignment.topLeft,
        offset: onRight ? const Offset(8, 0) : const Offset(0, 6),
        child: onRight
            ? bubble
            : Align(alignment: Alignment.topLeft, child: bubble),
      ),
    );
  }
}
