import 'package:flutter/material.dart';

import '../../controllers/player_controller.dart';
import 'window_class.dart';

/// Material 3 导航目的地模型。
///
/// 只为「导航」服务：图标、标签、是否显示徽标。页面内容与业务状态仍由
/// 各页面自己持有（见方案文档「UI 层可替换边界」）。
class M3Destination {
  const M3Destination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// AppShell 的五个一级目的地（M3 建议 3–5 个）。
const List<M3Destination> kM3Destinations = <M3Destination>[
  M3Destination(label: '推荐', icon: Icons.explore_outlined, selectedIcon: Icons.explore),
  M3Destination(label: '排行榜', icon: Icons.bar_chart_outlined, selectedIcon: Icons.bar_chart),
  M3Destination(label: '电台', icon: Icons.radio_outlined, selectedIcon: Icons.radio),
  M3Destination(label: '曲库', icon: Icons.library_music_outlined, selectedIcon: Icons.library_music),
  M3Destination(label: '我的', icon: Icons.account_circle_outlined, selectedIcon: Icons.account_circle),
];

/// 搜索入口（在导航栏顶部的 FAB，而不是第五个 tab）。
const M3Destination kM3SearchDestination = M3Destination(
  label: '搜索',
  icon: Icons.search,
  selectedIcon: Icons.search,
);

/// 导航外壳输入：完全由父级（AppShell）注入，自身不持有业务状态。
class M3NavigationScaffold extends StatelessWidget {
  const M3NavigationScaffold({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onSearch,
    required this.body,
    required this.player,
    this.railExtended = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onSearch;
  final Widget body;
  final PlayerController player;
  final bool railExtended;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // M3 规范导航形态（按窗口宽度，不是设备类型）：
        // compact → NavigationBar；medium/expanded → NavigationRail；
        // large → NavigationDrawer（大屏不占底部，把高度留给内容）。
        if (M3WindowClass.usesDrawer(width)) {
          return _DrawerLayout(
            scheme: scheme,
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            onSearch: onSearch,
            body: body,
            railExtended: railExtended,
          );
        }
        if (M3WindowClass.usesRail(width)) {
          return _RailLayout(
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            onSearch: onSearch,
            body: body,
            player: player,
          );
        }
        return _BarLayout(
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          body: body,
        );
      },
    );
  }
}

/// compact：底部 NavigationBar + 顶部搜索 FAB。
class _BarLayout extends StatelessWidget {
  const _BarLayout({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: [
          for (final d in kM3Destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

/// medium / expanded：NavigationRail（含顶部搜索、底部迷你播放器）。
class _RailLayout extends StatelessWidget {
  const _RailLayout({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onSearch,
    required this.body,
    required this.player,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onSearch;
  final Widget body;
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    // expanded 起把 rail 展开成带文字的 extended 形态（M3 建议 ≥ 840dp）。
    final extended = M3WindowClass.isExpanded(width);
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: extended,
            labelType: extended ? null : NavigationRailLabelType.all,
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: extended
                  ? const SizedBox.shrink()
                  : IconButton.filledTonal(
                      tooltip: kM3SearchDestination.label,
                      // 点后立即失焦：避免关闭搜索页返回后导航按钮仍带
                      // 焦点高亮（M3 焦点环只在键盘路径出现，这里是兜底）。
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        onSearch();
                      },
                      icon: const Icon(Icons.search),
                    ),
            ),
            trailing: Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _RailMiniPlayer(player: player, extended: extended),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            destinations: [
              for (final d in kM3Destinations)
                NavigationRailDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: Text(d.label),
                ),
            ],
          ),
          VerticalDivider(width: 1, color: scheme.outlineVariant),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// large：NavigationDrawer 常驻 + 内容区。
class _DrawerLayout extends StatelessWidget {
  const _DrawerLayout({
    required this.scheme,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onSearch,
    required this.body,
    required this.railExtended,
  });

  final ColorScheme scheme;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onSearch;
  final Widget body;
  final bool railExtended;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          NavigationDrawer(
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Text(
                  '时音',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: SearchBar(
                  hintText: '搜索歌曲、歌手、专辑',
                  leading: const Icon(Icons.search),
                  elevation: const WidgetStatePropertyAll<double>(0),
                  onTap: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    onSearch();
                  },
                  onSubmitted: (_) => onSearch(),
                ),
              ),
              for (final d in kM3Destinations)
                NavigationDrawerDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: Text(d.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// rail / drawer 底部的迷你播放器（M3 卡片式，点击进全屏播放页）。
class _RailMiniPlayer extends StatelessWidget {
  const _RailMiniPlayer({required this.player, required this.extended});

  final PlayerController player;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: player,
      builder: (context, _) {
        final song = player.currentSong;
        if (song == null) return const SizedBox.shrink();
        if (!extended) {
          return IconButton(
            tooltip: '正在播放：${song.title}',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.album_outlined),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Card(
            color: scheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSecondaryContainer.withValues(alpha: .8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        tooltip: '上一首',
                        onPressed: player.previous,
                        icon: const Icon(Icons.skip_previous),
                      ),
                      IconButton.filled(
                        tooltip: player.isPlaying ? '暂停' : '播放',
                        onPressed: player.togglePlay,
                        icon: Icon(
                          player.isPlaying ? Icons.pause : Icons.play_arrow,
                        ),
                      ),
                      IconButton(
                        tooltip: '下一首',
                        onPressed: player.next,
                        icon: const Icon(Icons.skip_next),
                      ),
                    ],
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
