import 'package:flutter/material.dart';

import '../../controllers/player_controller.dart';
import 'm3_tokens.dart';

/// 悬浮底栏（设计稿：2 项胶囊 + 右侧圆形唱片）。
///
/// 视觉参数全部来自设计稿（390×844 画板）：
/// - 整体容器：[50,734] 223×64 → 距屏 24/25、高 64、圆角 full；
///   底色 `surface`、描边 `secondary` 3px；
/// - 选中胶囊：[55,739] 134×54 → 内缩 4、高 54、圆角 full、`primary` 底；
/// - 未选中项：`surface` 描边胶囊，文字 `primary`；
/// - 唱片按钮：[289,734] 64×64 圆形，`surface` 底 + `primary` 3px 描边，
///   内部 [294,739] 54×54 `surfaceContainerHighest` 圆片。
///
/// 交互：点按切换；左右滑动切换（方向手势沿整条底栏）。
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
  static const double horizontalInset = 24;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(horizontalInset, 0, horizontalInset, 16),
      child: Row(
        children: [
          // 底栏本体：宽度随内容（两个胶囊），与唱片按钮之间留 16 间距。
          Expanded(
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v.abs() < 240) return;
                // 左滑 → 我的；右滑 → 首页。
                onSelected(v < 0 ? 1 : 0);
              },
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(M3Shape.extraLarge),
                  border: Border.all(color: scheme.secondary, width: 3),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    _NavPill(
                      label: '首页',
                      icon: Icons.home_outlined,
                      selected: selectedIndex == 0,
                      stretch: selectedIndex == 0,
                      onTap: () => onSelected(0),
                    ),
                    const SizedBox(width: 4),
                    _NavPill(
                      label: '我的',
                      icon: Icons.person_outline,
                      selected: selectedIndex == 1,
                      stretch: selectedIndex == 1,
                      onTap: () => onSelected(1),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          _DiscButton(player: player, onTap: onOpenPlayer),
        ],
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.stretch,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool stretch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = selected ? scheme.onPrimary : scheme.primary;
    return Expanded(
      flex: stretch ? 134 : 85,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected ? scheme.primary : scheme.surface,
          borderRadius: BorderRadius.circular(M3Shape.extraLarge),
          child: InkWell(
            borderRadius: BorderRadius.circular(M3Shape.extraLarge),
            onTap: onTap,
            child: Container(
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(M3Shape.extraLarge),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outline,
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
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
                      color: fg,
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                    ),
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

/// 圆形唱片按钮（设计稿 [289,734] 64×64 + 内圈 54×54）。
class _DiscButton extends StatelessWidget {
  const _DiscButton({required this.player, required this.onTap});

  final PlayerController player;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        final song = player.currentSong;
        return Semantics(
          button: true,
          label: song == null ? '打开播放器' : '正在播放：${song.title}',
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: M3FloatingNavBar.height,
              height: M3FloatingNavBar.height,
              // z8 圆形：surface 底 + primary 描边
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.surface,
                border: Border.all(color: scheme.primary, width: 3),
              ),
              // z9：54×54 surfaceContainerHighest 内片
              padding: const EdgeInsets.all(5),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.surfaceContainerHighest,
                  border: Border.all(color: scheme.surface, width: 2),
                ),
                child: Icon(
                  song == null
                      ? Icons.music_note
                      : (player.isPlaying ? Icons.pause : Icons.play_arrow),
                  color: scheme.primary,
                  size: 24,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
