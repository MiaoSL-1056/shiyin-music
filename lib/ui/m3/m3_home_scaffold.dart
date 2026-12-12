import 'package:flutter/material.dart';

import 'm3_home_search_header.dart';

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
    this.onIdentify,
    this.onSearchWithQuery,
  });

  final String title;
  final int sectionIndex;
  final ValueChanged<int> onSectionSelected;
  final VoidCallback onSearch;
  final VoidCallback? onSettings;
  final Widget body;
  final Widget? trailing;

  /// 搜索胶囊内的「♫」识曲入口（不支持识曲的平台传 null）。
  final VoidCallback? onIdentify;

  /// 首页胶囊内直接提交的关键词。
  final ValueChanged<String>? onSearchWithQuery;

  static const List<(String, IconData)> _sections = [
    ('推荐', Icons.auto_awesome_outlined),
    ('排行榜', Icons.bar_chart),
    ('电台', Icons.radio),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 标题（搜索胶囊已移到首页底部悬浮区，见 M3HomeBottomSearch）。
            M3HomeSearchHeader(
              title: title,
              onSearch: onSearch,
              onIdentify: onIdentify,
              onSearchWithQuery: onSearchWithQuery,
              showSearch: false,
            ),
            if (onSettings != null)
              // 设置入口收紧为页头右上角图标（M3 顶部应用栏动作位）。
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: '设置',
                    onPressed: onSettings,
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ),
              ),
            // M3 一级/二级页签（primary tabs）：横向排列、选中项带
            // secondaryContainer 胶囊指示器。
            //
            // 不用 SegmentedButton：它的「单选且不允许清空」规则会把
            // 「再次点选当前页签」吞掉（`_handleOnPressed` 里 validChange 为
            // false 时不回调），而本项目有「点当前分区 = 回顶并刷新」的
            // 既有交互，必须每次点按都拿到回调。
            _SectionTabs(
              sections: _sections,
              selectedIndex: sectionIndex,
              onSelected: onSectionSelected,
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

/// M3 primary tabs：胶囊指示器 + 文字/图标，点按「当前项」也回调。
class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    required this.sections,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<(String, IconData)> sections;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final expanded = MediaQuery.sizeOf(context).width >= 840;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: expanded ? 24 : 16),
      child: Row(
        children: [
          for (final (i, item) in sections.indexed)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onSelected(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: i == selectedIndex
                          ? scheme.secondaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.$2,
                          size: 18,
                          color: i == selectedIndex
                              ? scheme.onSecondaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          item.$1,
                          key: ValueKey('section_tab_$i'),
                          style: textTheme.labelLarge?.copyWith(
                            color: i == selectedIndex
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

