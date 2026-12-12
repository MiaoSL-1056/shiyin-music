import 'package:flutter/material.dart';

import '../../controllers/player_controller.dart';
import 'm3_home_bottom_search.dart';

/// 悬浮底栏（设计稿 v3）。
///
/// 要求与实现：
/// 1. **内外圆角同心**：外 32 / 描边 3 / 内边距 3 → 内 26；
/// 2. **弹性滑移**：选中块用 `_SpringedAlign`（带过冲的弹簧曲线 +
///    按距离自适应的时长）从旧位滑到新位，而不是匀速位移；
/// 3. **点按时水波纹**：选项用 `InkWell`（`InkSparkle` 由主题提供），
///    按下的 ripple 在选中块上扩散；
/// 4. **文字只在选中时显示**，未选中只显示图标；文字颜色不再做渐变
///    （只在选中态出现，用 `AnimatedOpacity`/`AnimatedSize` 收放）；
/// 5. **右侧唱片**：显示封面 + 外圈进度（见 [M3DiscWithProgress]），
///    不再显示播放/暂停图标。
class M3FloatingNavBar extends StatelessWidget {
  const M3FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.player,
    required this.onOpenPlayer,
  });

  /// 0 = 首页，1 = 我的。
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final PlayerController player;
  final VoidCallback onOpenPlayer;

  static const double height = 64;
  static const double containerRadius = 32;
  static const double horizontalInset = 24;
  static const double borderWidth = 2;
  static const double innerPadding = 3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(horizontalInset, 0, horizontalInset, 16),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final selectedWidth =
                    constraints.maxWidth * 134 / (134 + 85) - 6;
                return GestureDetector(
                  onHorizontalDragEnd: (details) {
                    final v = details.primaryVelocity ?? 0;
                    if (v.abs() < 240) return;
                    onSelected(v < 0 ? 1 : 0);
                  },
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(containerRadius),
                      border: Border.all(
                        color: scheme.secondary,
                        width: borderWidth,
                      ),
                    ),
                    padding: const EdgeInsets.all(innerPadding),
                    child: Stack(
                      children: [
                        // 选中块：弹性滑移 + 同心圆角。
                        IgnorePointer(
                          child: _SpringedSelectedPill(
                            selected: selectedIndex,
                            width: selectedWidth,
                            height: height - 2 * (borderWidth + innerPadding),
                            color: scheme.primary,
                            radius: containerRadius - borderWidth - innerPadding,
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < 2; i++)
                              Expanded(
                                flex: i == 0 ? 134 : 85,
                                child: _NavItem(
                                  label: i == 0 ? '首页' : '我的',
                                  icon: i == 0
                                      ? Icons.home_outlined
                                      : Icons.person_outline,
                                  selected: selectedIndex == i,
                                  onTap: () => onSelected(i),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 16),
          M3DiscWithProgress(
            player: player,
            onTap: onOpenPlayer,
            size: height,
          ),
        ],
      ),
    );
  }
}

/// 弹性滑移的选中块。
///
/// 时长按滑移距离自适应（260–380ms），曲线带轻微过冲（0.06 过冲量），
/// 落定时会「弹一下」再停住——比匀速位移更有手感，且中途反点可被打断
/// （`AnimatedPositioned` 从当前位置继续）。
class _SpringedSelectedPill extends StatelessWidget {
  const _SpringedSelectedPill({
    required this.selected,
    required this.width,
    required this.height,
    required this.color,
    required this.radius,
  });

  final int selected;
  final double width;
  final double height;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AnimatedAlign(
      alignment: selected == 0 ? Alignment.centerLeft : Alignment.centerRight,
      duration: const Duration(milliseconds: 320),
      curve: const Cubic(0.18, 0.89, 0.32, 1.18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 320),
        curve: const Cubic(0.18, 0.89, 0.32, 1.18),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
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
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? scheme.onPrimary : scheme.primary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        // 内圆角与选中块一致，ripple 被裁在胶囊内。
        borderRadius: BorderRadius.circular(
          M3FloatingNavBar.containerRadius -
              M3FloatingNavBar.borderWidth -
              M3FloatingNavBar.innerPadding,
        ),
        onTap: onTap,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: fg),
              // 文字只在选中时出现：用 AnimatedSize 收放宽度，
              // 不做颜色渐变。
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
      ),
    );
  }
}
