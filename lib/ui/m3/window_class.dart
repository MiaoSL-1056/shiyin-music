/// Material 3 窗口尺寸分级（与 M3 规范一致，按窗口宽度而非设备类型）。
///
/// | 分级 | 宽度 | 导航形态 | 页面布局 |
/// |---|---|---|---|
/// | compact | <600 | 底部 NavigationBar | 单栏 + FAB |
/// | medium  | 600–839 | NavigationRail | list-detail |
/// | expanded| 840–1199 | NavigationRail | supporting pane |
/// | large   | ≥1200 | NavigationDrawer | 三栏 |
class M3WindowClass {
  const M3WindowClass._();

  static const double compactMax = 600;
  static const double mediumMax = 840;
  static const double expandedMax = 1200;

  static bool isCompact(double width) => width < compactMax;

  static bool isMedium(double width) =>
      width >= compactMax && width < mediumMax;

  static bool isExpanded(double width) =>
      width >= mediumMax && width < expandedMax;

  static bool isLarge(double width) => width >= expandedMax;

  /// medium + expanded 使用 NavigationRail。
  static bool usesRail(double width) => width >= compactMax && width < expandedMax;

  /// large 及以上使用 NavigationDrawer。
  static bool usesDrawer(double width) => width >= expandedMax;

  /// 渲染窗口分级名称（便于调试/日志）。
  static String name(double width) {
    if (isLarge(width)) return 'large';
    if (isExpanded(width)) return 'expanded';
    if (isMedium(width)) return 'medium';
    return 'compact';
  }
}
