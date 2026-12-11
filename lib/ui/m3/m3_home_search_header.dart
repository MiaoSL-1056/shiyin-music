import 'package:flutter/material.dart';

import '../m3/m3_tokens.dart';

/// 首页顶部区域（设计稿：标题 + 搜索胶囊 + 分区页签）。
///
/// 设计稿元素：
/// - 标题 [50,49]：「首页」，30px / w500 / onSurface，左对齐 50、上 49；
/// - 搜索胶囊 [50,672] 304×48：`surface` 底、`primary` 3px 描边、圆角 full，
///   占位文案「你所寻找的……」20px `primary`；
/// - 胶囊右侧 [246,677] 38×38 圆形「♫」入口（听歌识曲）；
/// - 胶囊内右侧 [288,677] 61×38「搜索」实心按钮 `primary` 底 `onPrimary` 字。
///
/// 设计稿里搜索胶囊画在 y=672，属于底栏上方；实现里把它固定在内容区顶部
/// （M3 的搜索入口惯例），避免遮挡内容。
class M3HomeSearchHeader extends StatelessWidget {
  const M3HomeSearchHeader({
    super.key,
    required this.title,
    this.searchHint = '你所寻找的……',
    required this.onSearch,
    this.onIdentify,
    this.showSearch = true,
    this.showTitle = true,
  });

  final String title;
  final String searchHint;
  final VoidCallback onSearch;
  final VoidCallback? onIdentify;
  final bool showSearch;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showTitle)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 12),
              child: Text(
                title,
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: 30,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurface,
                ),
              ),
            ),
          if (showSearch)
            _SearchCapsule(
              hint: searchHint,
              onSearch: onSearch,
              onIdentify: onIdentify,
            ),
        ],
      ),
    );
  }
}

class _SearchCapsule extends StatelessWidget {
  const _SearchCapsule({
    required this.hint,
    required this.onSearch,
    this.onIdentify,
  });

  final String hint;
  final VoidCallback onSearch;
  final VoidCallback? onIdentify;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      height: 48,
      child: Material(
        color: scheme.surface,
        shape: const StadiumBorder(
          side: BorderSide(width: 3),
        ),
        // StadiumBorder 的 side 颜色不随主题走，这里显式指定。
        child: CustomPaint(
          painter: _StadiumOutlinePainter(color: scheme.primary, width: 3),
          child: Row(
            children: [
              if (onIdentify != null) ...[
                const SizedBox(width: 6),
                // 设计稿 z19：38×38 圆形「♫」入口。
                SizedBox.square(
                  dimension: 38,
                  child: IconButton(
                    tooltip: '听歌识曲',
                    padding: EdgeInsets.zero,
                    onPressed: onIdentify,
                    icon: Icon(
                      Icons.music_note,
                      size: 20,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ] else
                const SizedBox(width: 18),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSearch,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w400,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ),
              ),
              // 设计稿 z2：61×38「搜索」实心胶囊。
              Padding(
                padding: const EdgeInsets.only(right: 5),
                child: SizedBox(
                  height: 38,
                  child: FilledButton(
                    onPressed: onSearch,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(61, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      shape: const StadiumBorder(),
                      textStyle: textTheme.titleSmall?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('搜索'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 3px 主色胶囊描边（StadiumBorder 自带 side 在主题切换时不重绘颜色，
/// 这里用 painter 保证始终取当前 colorScheme.primary）。
class _StadiumOutlinePainter extends CustomPainter {
  _StadiumOutlinePainter({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width / 2, width / 2, size.width - width, size.height - width),
        Radius.circular(size.height / 2),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _StadiumOutlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.width != width;
}

/// 悬浮迷你播放条（设计稿里首页底部第二块：封面 + 歌名 + 播放键）。
///
/// 底栏已含 64dp 的唱片按钮，这里做「正在播放」的横向信息条，浮在底栏之上。
class M3FloatingPlayerBar extends StatelessWidget {
  const M3FloatingPlayerBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.onPlayPause,
    required this.isPlaying,
    required this.leading,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback onPlayPause;
  final bool isPlaying;
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(M3Shape.extraLarge),
      child: InkWell(
        borderRadius: BorderRadius.circular(M3Shape.extraLarge),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 8, 6),
          child: Row(
            children: [
              SizedBox.square(dimension: 44, child: leading),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isPlaying ? '暂停' : '播放',
                onPressed: onPlayPause,
                icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
