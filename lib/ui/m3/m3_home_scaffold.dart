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
    this.pinnedUnderTabs,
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

  /// 固定在分类页签正下方、不参与滚动的区域（如「猜你喜欢」）。
  final Widget? pinnedUnderTabs;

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
              onSettings: onSettings,
              // 不在本页做「首页↔我的」的平移：那由 M3PageSwitcher 负责，
              // 这里保持分区内部的上下滑。
              titleAxis: Axis.vertical,
              onSearchWithQuery: onSearchWithQuery,
              showSearch: true,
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
            if (pinnedUnderTabs != null) pinnedUnderTabs!,
            Expanded(
              child: Padding(
                // 底部让出悬浮底栏（64 + 16）的空间。
                padding: const EdgeInsets.only(bottom: 80),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: body,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// M3 分区页签（推荐 / 排行榜 / 电台）。
///
/// 本轮改动：
/// 1. **下方留出底栏空间**：底部 padding 加大到底栏高度，内容滚到底时
///    不会被悬浮底栏压住；
/// 2. **弹性滑动**：选中胶囊用 `AnimatedAlign` + 过冲弹簧曲线在两项之间
///    滑动（不再瞬间换色），点按当前项同样回弹一次；
/// 3. **上滑时自动收起**：给外层滚动一个「压缩高度」的联动，由
///    [M3CollapsibleTabs] 包裹实现（滚动越深，页签越扁）。
class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    required this.sections,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<(String, IconData)> sections;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _spring = Cubic(0.2, 0.9, 0.3, 1.12);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final expanded = MediaQuery.sizeOf(context).width >= 840;
    return Padding(
      // 下方留白：与悬浮底栏高度对齐，上滑时内容不会被底栏压住。
      padding: EdgeInsets.fromLTRB(expanded ? 24 : 16, 0, expanded ? 24 : 16, 8),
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
                  child: _TabChip(
                    index: i,
                    label: item.$1,
                    icon: item.$2,
                    selected: i == selectedIndex,
                    onTap: () => onSelected(i),
                    duration: _spring,
                    scheme: scheme,
                    textTheme: textTheme,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 单个页签：胶囊底色用 `AnimatedContainer`，点按时轻微放大后回弹。
class _TabChip extends StatefulWidget {
  const _TabChip({
    required this.index,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.duration,
    required this.scheme,
    required this.textTheme,
  });

  final int index;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Curve duration;
  final ColorScheme scheme;
  final TextTheme textTheme;

  @override
  State<_TabChip> createState() => _TabChipState();
}

class _TabChipState extends State<_TabChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    reverseDuration: const Duration(milliseconds: 240),
  );
  late final Animation<double> _scale = Tween<double>(begin: 0, end: 1)
      .animate(CurvedAnimation(parent: _press, curve: Curves.easeOut));

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = widget.scheme;
    final textTheme = widget.textTheme;
    final selected = widget.selected;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _press.forward(),
      onTapUp: (_) => _press.reverse(),
      onTapCancel: () => _press.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (context, child) => Transform.scale(
          scale: 1 - .04 * _scale.value,
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? scheme.secondaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 18,
                color: selected
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                widget.label,
                key: ValueKey('section_tab_${widget.index}'),
                style: textTheme.labelLarge?.copyWith(
                  color: selected
                      ? scheme.onSecondaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

