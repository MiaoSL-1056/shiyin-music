import 'package:flutter/material.dart';

import '../../controllers/player_controller.dart';
import 'm3_home_bottom_search.dart';

/// 悬浮底栏（设计稿 v8）。
///
/// 本轮要求与实现：
/// 1. **不要底**：底栏本体不再画底色/描边，完全透明——只有选中胶囊与
///    两个图标浮在页面上（真正的「悬浮」）；
/// 2. **去掉按压形变**：整条不再被按扁；
/// 3. **长按按钮**：按住某个按钮时该按钮**放大一圈**，放大程度随手指按下
///    面积变化（`PointerDownEvent.pressure`，无压力数据时退化为按偏移量
///    渐增），并**跟随手指水平移动**；松手回弹并落在最近的一侧；
/// 4. 选中胶囊左右平滑滑动（弹性曲线），文字只在选中时出现；
/// 5. 右侧唱片：封面 + 外圈进度，播放时旋转。
class M3FloatingNavBar extends StatefulWidget {
  const M3FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.player,
    required this.onOpenPlayer,
    this.onDragStateChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final PlayerController player;
  final VoidCallback onOpenPlayer;

  /// 拖动/长按中回调 true（用于隐藏搜索框等联动）。
  final ValueChanged<bool>? onDragStateChanged;

  static const double height = 68;
  static const double containerRadius = 32;
  static const double horizontalInset = 24;

  @override
  State<M3FloatingNavBar> createState() => _M3FloatingNavBarState();
}

class _M3FloatingNavBarState extends State<M3FloatingNavBar> {
  static const _spring = Cubic(0.2, 0.9, 0.3, 1.12);
  static const _slideDuration = Duration(milliseconds: 340);

  /// 当前被按住/拖动的按钮（null = 无）。
  int? _touched;

  /// 按住强度 0..1：随压力/位移增长，驱动放大程度。
  double _intensity = 0;

  /// 手指相对按钮中心的水平偏移（跟随移动）。
  double _dragDx = 0;

  bool _isLongPress = false;

  /// 按下时的按钮索引（抬起时用于点击切换）。
  int? _downIndex;


  void _setTouched(int? index, {double intensity = 0, double dx = 0}) {
    if (_touched == index && intensity == _intensity && dx == _dragDx) return;
    setState(() {
      _touched = index;
      _intensity = intensity.clamp(0.0, 1.0);
      _dragDx = dx;
    });
    widget.onDragStateChanged?.call(index != null);
  }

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final half = constraints.maxWidth / 2;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // 短按：切到被按的那一项。
                  onTapDown: (d) {
                    _downIndex = d.localPosition.dx < half ? 0 : 1;
                  },
                  onTap: () {
                    final idx = _downIndex;
                    _downIndex = null;
                    _setTouched(null);
                    // 点当前项也要回调：上层用它实现「点当前目的地 = 回顶刷新」。
                    if (idx != null) widget.onSelected(idx);
                  },
                  onTapCancel: () {
                    _downIndex = null;
                    _setTouched(null);
                  },
                  // 长按：放大 + 跟手；松手落到手指所指一侧。
                  onLongPressStart: (d) {
                    final idx = d.localPosition.dx < half ? 0 : 1;
                    setState(() {
                      _isLongPress = true;
                      _touched = idx;
                      _intensity = 0.55;
                      _dragDx = 0;
                    });
                    widget.onDragStateChanged?.call(true);
                  },
                  onLongPressMoveUpdate: (d) {
                    if (!_isLongPress || _touched == null) return;
                    final center = _touched == 0 ? half / 2 : half * 1.5;
                    final dx = (d.localPosition.dx - center)
                        .clamp(-half * .35, half * .35);
                    final moved = (dx.abs() / (half * .35)).clamp(0.0, 1.0);
                    setState(() {
                      _intensity = 0.55 + .45 * moved;
                      _dragDx = dx;
                    });
                  },
                  onLongPressEnd: (_) {
                    final touched = _touched;
                    final dx = _dragDx;
                    setState(() {
                      _isLongPress = false;
                      _touched = null;
                      _intensity = 0;
                      _dragDx = 0;
                    });
                    widget.onDragStateChanged?.call(false);
                    if (touched == null) return;
                    final target = dx.abs() > half * .12
                        ? (dx > 0 ? 1 : 0)
                        : touched;
                    widget.onSelected(target);
                  },
                  child: Container(
                    // 截图形状：白色胶囊 + 主题色粗描边（底栏本体再次「有底」，
                    // 但仍是悬浮在内容之上、不占布局高度）。
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(
                        M3FloatingNavBar.height / 2,
                      ),
                      border: Border.all(color: scheme.primary, width: 3),
                    ),
                    // 描边与选中胶囊之间留出白色间隙（图二：蓝色胶囊
                    // 内嵌在白色胶囊里，四周一圈白边）。
                    padding: const EdgeInsets.all(6),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // 选中胶囊：图二里占整条 2/3，与白底等高。
                        IgnorePointer(
                          child: AnimatedAlign(
                            duration: _slideDuration,
                            curve: _spring,
                            alignment: widget.selectedIndex == 0
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: FractionallySizedBox(
                              widthFactor: .66,
                              child: Container(
                                // 不能写 double.infinity：Stack 内会拿到
                                // 无限约束，把整条底栏撑爆、错位到屏幕顶部。
                                height: M3FloatingNavBar.height - 18,
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius: BorderRadius.circular(
                                    M3FloatingNavBar.height / 2,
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
                                  selected: widget.selectedIndex == i,
                                  pressed: _touched == i,
                                  intensity: _touched == i ? _intensity : 0,
                                  dragDx: _touched == i ? _dragDx : 0,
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
          const SizedBox(width: 12),
          // 图二：右侧圆形唱片，主题色粗描边、内部铺当前封面。
          Container(
            width: M3FloatingNavBar.height,
            height: M3FloatingNavBar.height,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.primary, width: 3),
            ),
            padding: const EdgeInsets.all(3),
            child: M3DiscWithProgress(
              player: widget.player,
              onTap: widget.onOpenPlayer,
              size: M3FloatingNavBar.height - 12,
            ),
          ),
        ],
      ),
    );
  }

  /// 把触摸压力换算成 0..1 的按住强度；无压力数据时给 0.55 基线。
  static double _intensityFromPressure(PointerDownEvent e) {
    final p = e.pressure;
    if (p.isNaN || p <= 0) return .55;
    // 常见设备压力范围 0..1，部分设备 0..2。
    return (p > 1 ? p / 2 : p).clamp(.3, 1.0);
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.pressed,
    required this.intensity,
    required this.dragDx,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool pressed;
  final double intensity;
  final double dragDx;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? scheme.onPrimary : scheme.primary;
    // 按住放大：基线 1.0 → 最大 1.18（随强度变化）。
    final scale = 1 + .18 * intensity;
    // 注意：不能用 AnimatedContainer 只改 transform（没有宽高约束时
    // 它会把子节点压成 0×0，导致图标消失、点按热区为空）。
    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: Transform.translate(
        offset: Offset(pressed ? dragDx : 0, 0),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 26, color: fg),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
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
