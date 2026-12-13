import 'package:flutter/material.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

/// Body of a bottom bar shell: one navigator per tab, all kept alive, with a cross-fade on a tab change.
///
/// The new tab fades in over the old one, which stays fully drawn below until the end, so the screen
/// never shows the empty background between the two (the blink of a fade through). When the old tab
/// is the one on top of the stack, it fades out over the new one instead. Under reduce motion the new
/// tab shows at once.
///
/// Tabs off screen keep their state (scroll, loaded data, stacked screens) but are offstage, with
/// their animations paused.
class TabSwitcher extends StatefulWidget {
  const TabSwitcher({required this.currentIndex, required this.children, super.key});

  /// Index of the tab on screen, in [children].
  final int currentIndex;

  /// One widget per tab, usually the branch navigators of a `StatefulShellRoute`.
  final List<Widget> children;

  @override
  State<TabSwitcher> createState() => _TabSwitcherState();
}

class _TabSwitcherState extends State<TabSwitcher> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, value: 1);

  /// Tab still drawn while the cross-fade runs; `null` when no change is running.
  int? _leaving;

  @override
  void didUpdateWidget(TabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex == widget.currentIndex) return;
    if (context.reduceMotion) {
      _controller.value = 1;
      _leaving = null;
      return;
    }
    final leaving = oldWidget.currentIndex;
    _leaving = leaving;
    _controller.duration = context.motion.medium;
    _controller.forward(from: 0).whenCompleteOrCancel(() {
      // A newer change cancels this one: its own end clears the tab it is fading.
      if (mounted && _leaving == leaving) setState(() => _leaving = null);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _controller, curve: context.motion.enter);
    return Stack(
      fit: StackFit.expand,
      children: [for (var index = 0; index < widget.children.length; index++) _layer(index, fade)],
    );
  }

  /// Same widgets for every tab in every state, so no tab loses its state when the change starts or ends.
  Widget _layer(int index, Animation<double> fade) {
    final current = index == widget.currentIndex;
    final leaving = _leaving;
    final visible = current || index == leaving;
    return Offstage(
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: IgnorePointer(
          ignoring: !current,
          child: FadeTransition(opacity: _opacityOf(index, leaving, fade), child: widget.children[index]),
        ),
      ),
    );
  }

  /// Only the one of the two tabs drawn on top fades: the other stays solid below it.
  Animation<double> _opacityOf(int index, int? leaving, Animation<double> fade) {
    if (leaving == null) return kAlwaysCompleteAnimation;
    final current = widget.currentIndex;
    if (index == current && current > leaving) return fade;
    if (index == leaving && leaving > current) return ReverseAnimation(fade);
    return kAlwaysCompleteAnimation;
  }
}
