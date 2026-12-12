import 'package:flutter/material.dart';

import 'm3_search_capsule.dart';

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
    this.onSearchWithQuery,
    this.onSettings,
    this.showSearch = true,
    this.showTitle = true,
  });

  final String title;
  final String searchHint;
  final VoidCallback onSearch;

  /// 胶囊内直接提交的关键词（为空时退回 [onSearch]）。
  final ValueChanged<String>? onSearchWithQuery;

  /// 设置入口（设计稿：紧挨在大标题右侧）。
  final VoidCallback? onSettings;
  final VoidCallback? onIdentify;
  final bool showSearch;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      // 与「我的」页使用同一组边距：左 20、上 40、右 8、下 12。
      padding: const EdgeInsets.fromLTRB(20, 40, 8, 12),
      child: Row(
        children: [
          if (showTitle)
            Text(
              title,
              style: textTheme.headlineMedium?.copyWith(
                fontSize: 30,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface,
              ),
            ),
          if (onSettings != null) ...[
            const SizedBox(width: 4),
            IconButton(
              tooltip: '设置',
              onPressed: onSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
          const Spacer(),
          if (showSearch)
            M3SearchCapsule(
              hintText: searchHint,
              onSearch: (keyword) {
                final handler = onSearchWithQuery;
                if (handler != null) {
                  handler(keyword);
                } else {
                  onSearch();
                }
              },
              onIdentify: onIdentify,
            ),
        ],
      ),
    );
  }
}

