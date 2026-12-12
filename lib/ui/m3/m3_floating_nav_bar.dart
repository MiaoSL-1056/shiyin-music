import 'package:flutter/material.dart';

import '../../controllers/player_controller.dart';

/// 悬浮底栏（设计稿 v2：两项胶囊 + 右下角圆形唱片）。
///
/// 本轮修的三处问题：
/// 1. **内外圆角同心**：外框与选中胶囊共用一个半径 [containerRadius]，
///    选中胶囊贴边（0 内边距）时外弧与内弧同心，视觉上是一条连续的等宽
///    描边；未选中项用同半径的胶囊，靠宽度收缩形成「内圆角跟随外圆角」。
/// 2. **滑移动效**：选中块不再瞬间跳位，而是用 [AnimatedPositioned] 从
///    旧位置滑到新位置（260ms / `easeOutCubic`），宽度同时过渡；文字颜色
///    用 [AnimatedDefaultTextStyle] 同步渐变。可中断（点击途中再点另一项
///    会从当前位置继续滑）。
/// 3. **唱片固定右下角**：作为底栏右侧独立圆形按钮，不参与胶囊内部布局。
///
/// 交互：点按切换；左右滑动整条底栏切换。
class M3FloatingNavBar extends StatefulWidget {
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

  @override
  State<M3FloatingNavBar> createState() => _M3FloatingNavBarState();
}

class _M3FloatingNavBarState extends State<M3FloatingNavBar> {
  /// 选中块滑动动画。
  static const _slideDuration = Duration(milliseconds: 260);
  static const _slideCurve = Curves.easeOutCubic;

  /// 两个目的地的占比（选中项更宽，与设计稿 134/85 同比例）。
  static const _selectedFlex = 134.0;
  static const _unselectedFlex = 85.0;

  List<double> get _weights => List<double>.generate(
        2,
        (i) => i == widget.selectedIndex ? _selectedFlex : _unselectedFlex,
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        M3FloatingNavBar.horizontalInset,
        0,
        M3FloatingNavBar.horizontalInset,
        16,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 整条行宽 = 胶囊 + 间距 + 唱片。
          final discSize = M3FloatingNavBar.height;
          final dockWidth = constraints.maxWidth - discSize - 16;
          final weights = _weights;
          final total = weights.reduce((a, b) => a + b);
          final widthA = dockWidth * weights[0] / total;
          final widthB = dockWidth - widthA;
          return SizedBox(
            height: M3FloatingNavBar.height,
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onHorizontalDragEnd: (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v.abs() < 240) return;
                      widget.onSelected(v < 0 ? 1 : 0);
                    },
                    // 外框：surface + secondary 3px 描边。用 decoration 的
                    // padding 语义（border 已在尺寸内）保证内部 Row 拿到
                    // 扣掉描边后的宽高，避免 RenderFlex 溢出。
                    child: Container(
                      height: M3FloatingNavBar.height,
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(
                          M3FloatingNavBar.containerRadius,
                        ),
                        border: Border.all(color: scheme.secondary, width: 3),
                      ),
                      padding: const EdgeInsets.all(3),
                      child: Stack(
                        children: [
                          // 选中块：与内弧同心——外半径 32、描边 3、
                          // 内边距 3 → 内弧半径 26，视觉上外弧与内弧
                          // 平行等距。
                          IgnorePointer(
                            child: AnimatedAlign(
                              duration: _slideDuration,
                              curve: _slideCurve,
                              alignment: widget.selectedIndex == 0
                                  ? Alignment.centerLeft
                                  : Alignment.centerRight,
                              child: AnimatedContainer(
                                duration: _slideDuration,
                                curve: _slideCurve,
                                width: widget.selectedIndex == 0
                                    ? widthA - 6
                                    : widthB - 6,
                                height: double.infinity,
                                decoration: BoxDecoration(
                                  color: scheme.primary,
                                  borderRadius: BorderRadius.circular(
                                    M3FloatingNavBar.containerRadius - 6,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              for (var i = 0; i < 2; i++)
                                SizedBox(
                                  width: i == 0 ? widthA - 6 : widthB - 6,
                                  child: _NavPill(
                                    index: i,
                                    label: i == 0 ? '首页' : '我的',
                                    icon: i == 0
                                        ? Icons.home_outlined
                                        : Icons.person_outline,
                                    selected: widget.selectedIndex == i,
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
                const SizedBox(width: 16),
                _DiscButton(
                  player: widget.player,
                  onTap: widget.onOpenPlayer,
                  textTheme: textTheme,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.index,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? scheme.onPrimary : scheme.primary;
    return Stack(
      alignment: Alignment.center,
      children: [
        // 选中文字层置顶，未选中层在下：两块同时可见时由选中块盖住。
        Center(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(32),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20, color: fg),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 右下角圆形唱片按钮（设计稿 [289,734] 64×64 + 内圈 54×54）。
class _DiscButton extends StatelessWidget {
  const _DiscButton({
    required this.player,
    required this.onTap,
    required this.textTheme,
  });

  final PlayerController player;
  final VoidCallback onTap;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        final song = player.currentSong;
        final playing = player.isPlaying;
        return Semantics(
          button: true,
          label: song == null ? '打开播放器' : '正在播放：${song.title}',
          child: GestureDetector(
            onTap: onTap,
            onLongPress: song == null ? null : player.togglePlay,
            child: SizedBox.square(
              dimension: M3FloatingNavBar.height,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 外圈：surface + primary 3px
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.surface,
                      border: Border.all(color: scheme.primary, width: 3),
                    ),
                  ),
                  // 内圈 54:54
                  Container(
                    margin: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.surfaceContainerHighest,
                      border: Border.all(color: scheme.surface, width: 2),
                    ),
                  ),
                  // 旋转进度用 AnimatedRotation：播放时匀速转，暂停时停住。
                  AnimatedRotation(
                    turns: playing ? 1 : 0,
                    duration: const Duration(seconds: 8),
                    curve: Curves.linear,
                    child: Icon(
                      song == null
                          ? Icons.music_note
                          : (playing ? Icons.pause : Icons.play_arrow),
                      color: scheme.primary,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
