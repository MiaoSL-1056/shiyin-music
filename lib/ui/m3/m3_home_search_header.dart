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
    this.showSearch = true,
    this.showTitle = true,
  });

  final String title;
  final String searchHint;
  final VoidCallback onSearch;

  /// 胶囊内直接提交的关键词（为空时退回 [onSearch]）。
  final ValueChanged<String>? onSearchWithQuery;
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
            M3SearchCapsule(
              hintText: searchHint,
              // 胶囊内直接输入的关键词交给调用方打开结果页。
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
