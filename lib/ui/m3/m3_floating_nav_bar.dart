import 'package:flutter/material.dart';

import '../../controllers/player_controller.dart';
import 'm3_home_bottom_search.dart';

/// 悬浮底栏（设计稿 v5）。
///
/// 这一版解决「两个按钮位置不一样 / 不是一个整体」：
/// 1. **等宽两项**：两个选项各占一半（不再 134:85），选中块仍是滑动胶囊，
///    只在内部贴合当前项——两个按钮的视觉位置和尺寸完全对称；
/// 2. **整条可拖**：整条底栏都能横向拖动，拖到一定距离就切换，松手回弹到
///    最终归属；点击也能切换；
/// 3. **无 ripple，改弹性形变**：按下时整条胶囊轻微「压扁」（横向拉伸
///    2%、纵向压缩 4%，120ms），松手用带过冲的弹簧回弹；不再出现水波纹；
/// 4. **文字只在选中时显示**，未选中只显示图标（无颜色渐变）；
/// 5. 右侧唱片：封面 + 外圈进度环。
class M3FloatingNavBar extends StatefulWidget {
  const M3FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.player,
    required this.onOpenPlayer,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final PlayerController player;
  final VoidCallback onOpenPlayer;

  static const double height = 64;
  static const double containerRadius = 32;
  static const double horizontalInset = 24;
  static const double borderWidth = 3;
  static const double innerPadding = 3;

  @override
  State<M3FloatingNavBar> createState() => _M3FloatingNavBarState();
}

class _M3FloatingNavBarState extends State<M3FloatingNavBar>
    with SingleTickerProviderStateMixin {
  static const _spring = Cubic(0.18, 0.89, 0.32, 1.18);
  static const _slideDuration = Duration(milliseconds: 340);

  /// 按下时的「压扁」形变（单独的控制器，保证按下/松手可中断）。
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
    reverseDuration: const Duration(milliseconds: 260),
  );
  late final Animation<double> _pressScale = Tween<double>(begin: 0, end: 1)
      .animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));

  /// 拖动导致的临时选中预览（null = 用真实选中项）。
  int? _dragPreview;
  double _dragDx = 0;

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _pressIn() => _press.forward();
  void _pressOut() => _press.reverse();

  int get _effectiveIndex => _dragPreview ?? widget.selectedIndex;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        M3FloatingNavBar.horizontalInset,
        0,
        M3FloatingNavBar.horizontalInset,
        16,
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _pressScale,
              builder: (context, child) {
                // 按下：横向 1.02、纵向 0.96（被按扁的感觉）；松手回到 1。
                final p = _pressScale.value;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..scale(1 + .1 * p, 1 - .3 * p),
                  child: child,
                );
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _pressIn(),
                onHorizontalDragUpdate: (details) {
                  setState(() {
                    _dragDx += details.delta.dx;
                    // 拖动超过 24dp 就预览另一项（跟手）。
                    final target =
                        _dragDx > 24 ? 1 : (_dragDx < -24 ? 0 : _dragPreview);
                    _dragPreview = target;
                  });
                },
                onHorizontalDragEnd: (details) {
                  _pressOut();
                  final preview = _dragPreview;
                  setState(() {
                    _dragPreview = null;
                    _dragDx = 0;
                  });
                  if (preview != null && preview != widget.selectedIndex) {
                    widget.onSelected(preview);
                  }
                },
                onHorizontalDragCancel: () {
                  _pressOut();
                  setState(() {
                    _dragPreview = null;
                    _dragDx = 0;
                  });
                },
                child: Container(
                  height: M3FloatingNavBar.height,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(
                      M3FloatingNavBar.containerRadius,
                    ),
                    border: Border.all(
                      color: scheme.secondary,
                      width: M3FloatingNavBar.borderWidth,
                    ),
                  ),
                  padding: const EdgeInsets.all(
                    M3FloatingNavBar.innerPadding,
                  ),
                  child: Stack(
                    children: [
                      // 选中块：等宽两项，滑到左/右半区。
                      IgnorePointer(
                        child: AnimatedAlign(
                          duration: _slideDuration,
                          curve: _spring,
                          alignment: _effectiveIndex == 0
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: FractionallySizedBox(
                            widthFactor: .5,
                            child: Container(
                              height: double.infinity,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(
                                  M3FloatingNavBar.containerRadius -
                                      M3FloatingNavBar.borderWidth -
                                      M3FloatingNavBar.innerPadding,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (var i = 0; i < 2; i++)
                            Expanded(
                              child: _NavItem(
                                label: i == 0 ? '首页' : '我的',
                                icon: i == 0
                                    ? Icons.home_outlined
                                    : Icons.person_outline,
                                selected: _effectiveIndex == i,
                                onTapDown: _pressIn,
                                onTapUp: _pressOut,
                                onTapCancel: _pressOut,
                                onTap: () => widget.onSelected(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          M3DiscWithProgress(
            player: widget.player,
            onTap: widget.onOpenPlayer,
            size: M3FloatingNavBar.height,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.onTapDown,
    required this.onTapUp,
    required this.onTapCancel,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onTapDown;
  final VoidCallback onTapUp;
  final VoidCallback onTapCancel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? scheme.onPrimary : scheme.primary;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => onTapDown(),
      onTapUp: (_) => onTapUp(),
      onTapCancel: onTapCancel,
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: fg),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          color: fg,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
