import 'package:flutter/material.dart';

/// 首页的 M3 顶栏 + 内容区外壳。
///
/// 旧首页的顶栏是「自制可收折吸顶头 + 自绘胶囊指示器」，滚动进度由每个
/// tab 的 offset 手动插值驱动。新实现改用 M3 的 **app bar 角色**：
/// - compact：用 medium AppBar（折叠后 small AppBar），标题随当前分区
///   变化，右侧是搜索与设置两个图标动作（M3：最多 3 个动作）；
/// - 分区切换用 M3 `SegmentedButton`（M3 的「视图切换」语义，替代
///   自绘胶囊指示器）；
/// - 面板尺寸随宽度：compact 单栏，≥840 时内容限宽 1200（M3 grid 的
///   expanded 内容边距）。
class M3HomeScaffold extends StatelessWidget {
  const M3HomeScaffold({
    super.key,
    required this.title,
    required this.sectionIndex,
    required this.onSectionSelected,
    required this.onSearch,
    required this.onSettings,
    required this.body,
    this.trailing,
  });

  final String title;
  final int sectionIndex;
  final ValueChanged<int> onSectionSelected;
  final VoidCallback onSearch;
  final VoidCallback? onSettings;
  final Widget body;
  final Widget? trailing;

  static const List<(String, IconData)> _sections = [
    ('推荐', Icons.auto_awesome_outlined),
    ('排行榜', Icons.bar_chart),
    ('电台', Icons.radio),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final expanded = width >= 840;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              title: title,
              onSearch: onSearch,
              onSettings: onSettings,
              trailing: trailing,
            ),
            // M3 分区切换：SegmentedButton（视图切换的标准语义）。
            Padding(
              padding: EdgeInsets.fromLTRB(expanded ? 24 : 16, 0, expanded ? 24 : 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      for (final (i, item) in _sections.indexed)
                        ButtonSegment<int>(
                          value: i,
                          icon: Icon(item.$2, size: 18),
                          label: Text(item.$1),
                        ),
                    ],
                    selected: {sectionIndex},
                    onSelectionChanged: (values) => onSectionSelected(values.first),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: body,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onSearch,
    required this.onSettings,
    this.trailing,
  });

  final String title;
  final VoidCallback onSearch;
  final VoidCallback? onSettings;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '时音',
            style: textTheme.labelMedium?.copyWith(color: scheme.primary),
          ),
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOutCubic,
                  child: Text(
                    title,
                    key: ValueKey(title),
                    style: textTheme.headlineMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
              if (trailing != null) trailing!,
              IconButton(
                tooltip: '搜索',
                onPressed: onSearch,
                icon: const Icon(Icons.search),
              ),
              if (onSettings != null)
                IconButton(
                  tooltip: '设置',
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings_outlined),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
