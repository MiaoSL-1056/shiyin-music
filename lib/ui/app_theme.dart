import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design_tokens.dart';
import 'expressive.dart';
import 'form_factor.dart';

class AppTheme {
  static const blue = Color(0xFF1478FF);
  static const gold = Color(0xFFF6A200);
  static const musicRed = Color(0xFFFF2D55);

  /// 桌面形态的页面转场：三桌面平台统一为轻快 fade。
  static const Map<TargetPlatform, PageTransitionsBuilder>
      _desktopPageTransitions = <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.windows: _FadePageTransitionsBuilder(),
    TargetPlatform.macOS: _FadePageTransitionsBuilder(),
    TargetPlatform.linux: _FadePageTransitionsBuilder(),
  };

  static ThemeData light({Color? seedColor, bool transparentBackground = false}) {
    return _theme(Brightness.light,
        seedColor: seedColor ?? gold,
        transparentBackground: transparentBackground);
  }

  static ThemeData dark({Color? seedColor, bool transparentBackground = false}) {
    return _theme(Brightness.dark,
        seedColor: seedColor ?? gold,
        transparentBackground: transparentBackground);
  }

  static ThemeData _theme(
    Brightness brightness, {
    Color seedColor = gold,
    bool transparentBackground = false,
  }) {
    final isDark = brightness == Brightness.dark;
    // 桌面形态（OS 判定）才注入桌面主题层；测试经 debugDesktopFormFactorOverride 覆盖。
    final desktop = isDesktopFormFactor;
    final scheme = _expressiveScheme(seedColor, brightness);

    return ThemeData(
      useMaterial3: true,
      fontFamily: defaultTargetPlatform == TargetPlatform.windows
          ? 'Microsoft YaHei UI'
          : null,
      colorScheme: scheme,
      scaffoldBackgroundColor: transparentBackground
          ? Colors.transparent
          : (isDark ? const Color(0xFF06070A) : Colors.white),
      textTheme: const TextTheme(
        labelSmall: TextStyle(fontSize: 10, height: 1.2),
        bodySmall: TextStyle(fontSize: 12, height: 1.3),
        labelMedium: TextStyle(fontSize: 12, height: 1.3),
        bodyMedium: TextStyle(fontSize: 14, height: 1.4),
        labelLarge: TextStyle(fontSize: 14, height: 1.4),
        bodyLarge: TextStyle(fontSize: 16, height: 1.4),
        titleSmall: TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(fontSize: 18, height: 1.4, fontWeight: FontWeight.w600),
        titleLarge: TextStyle(fontSize: 20, height: 1.4, fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontSize: 20, height: 1.4, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontSize: 22, height: 1.4, fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontSize: 22, height: 1.4, fontWeight: FontWeight.w700),
      ),
      fontFamilyFallback: const [
        'Microsoft YaHei UI',
        'Microsoft YaHei',
        'SimHei',
        'PingFang SC',
        'Hiragino Sans GB',
        'Noto Sans CJK SC',
        'Noto Sans SC',
        'Source Han Sans SC',
        'Segoe UI',
        'SF Pro Display',
        'SF Pro Text',
        'Roboto',
        'Arial',
        'sans-serif',
      ],
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: transparentBackground
            ? Colors.transparent
            : Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        // AppBar 背景是 transparent，若不显式指定 systemOverlayStyle，iOS 会按
        // 「未知背景」推断，浅色页面会出现白字白底不可见（状态栏内容两行的
        // 根因之一）。注意 Android 的 statusBarIconBrightness 描述**前景**
        // （图标/文字）明暗，iOS 的 statusBarBrightness 描述**背景**明暗，
        // 两者语义相反，必须取镜像值。
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: scheme.surface,
          systemNavigationBarIconBrightness: isDark
              ? Brightness.light
              : Brightness.dark,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          highlightColor: scheme.primary.withValues(alpha: .08),
        ).copyWith(
          mouseCursor: desktop
              ? WidgetStateProperty.resolveWith<MouseCursor>(
                  (states) => states.contains(WidgetState.disabled)
                      ? SystemMouseCursors.basic
                      : SystemMouseCursors.click,
                )
              : null,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: ExpressiveShape.card(),
      ),
      // —— M3 Expressive 组件层（见 expressive.dart）——
      // 可变圆角（按压 12 → 常态 16 → 选中 28）+ 按压字形宽度 + 弹性回弹。
      filledButtonTheme: ExpressiveTheme.filledButton(desktop),
      elevatedButtonTheme: ExpressiveTheme.elevatedButton(desktop),
      outlinedButtonTheme: ExpressiveTheme.outlinedButton(desktop),
      textButtonTheme: ExpressiveTheme.textButton(desktop),
      segmentedButtonTheme: ExpressiveTheme.segmentedButton(),
      chipTheme: ExpressiveTheme.chip(scheme),
      floatingActionButtonTheme: ExpressiveTheme.fab(scheme),
      checkboxTheme: ExpressiveTheme.checkbox(scheme),
      radioTheme: ExpressiveTheme.radio(scheme, desktop),
      progressIndicatorTheme: ExpressiveTheme.progressIndicator(scheme),
      dialogTheme: ExpressiveTheme.dialog(scheme),
      snackBarTheme: ExpressiveTheme.snackBar(scheme),
      // 底部弹窗：桌面沿用原有紧凑 10px 顶部圆角；触屏改用 Expressive
      // 「矮款底部面板」——顶部圆角 28，拖拽把手加长加粗。
      bottomSheetTheme: desktop
          ? BottomSheetThemeData(
              backgroundColor: scheme.surface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              modalBackgroundColor: scheme.surfaceContainerLow,
              modalElevation: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              dragHandleColor: isDark
                  ? Colors.white.withValues(alpha: .28)
                  : Colors.black.withValues(alpha: .20),
              dragHandleSize: const Size(36, 4),
            )
          : BottomSheetThemeData(
              backgroundColor: scheme.surfaceContainerLow,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              modalBackgroundColor: scheme.surfaceContainerLow,
              modalElevation: 0,
              showDragHandle: true,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.expressiveXl),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              dragHandleColor: scheme.onSurfaceVariant.withValues(alpha: .4),
              dragHandleSize: const Size(32, 4),
            ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(
          alpha: isDark ? 1 : .55,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      // —— 桌面形态专属主题层 ——
      // 移动端/车机对应项为 null（= Flutter 默认），主题逐项不变。
      listTileTheme: desktop
          ? ListTileThemeData(
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(AppRadius.expressiveMd),
                ),
              ),
              mouseCursor: WidgetStateProperty.resolveWith<MouseCursor>(
                (states) => states.contains(WidgetState.disabled)
                    ? SystemMouseCursors.basic
                    : SystemMouseCursors.click,
              ),
            )
          : ListTileThemeData(
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(AppRadius.expressiveMd),
                ),
              ),
            ),
      switchTheme: ExpressiveTheme.switchTheme(scheme, desktop),
      scrollbarTheme: desktop ? _desktopScrollbarTheme(scheme) : null,
      tooltipTheme: desktop
          ? const TooltipThemeData(
              waitDuration: AppDesktopTheme.tooltipWaitDuration,
            )
          : null,
      pageTransitionsTheme: desktop
          ? const PageTransitionsTheme(builders: _desktopPageTransitions)
          : null,
    );
  }

  /// Material 3 Expressive 配色：以用户种子色走 `expressive` 动态配色
  /// 变体（高彩度柔和调、三级色与种子色拉开色相），再按本项目既有
  /// 语义覆写表面/文字层级。与改造前相比多出的信息只有「色板变体」，
  /// 所有角色名不变，残留调用点无需改动。
  static ColorScheme _expressiveScheme(Color seedColor, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.expressive,
    ).copyWith(
      primary: isDark ? _lighten(seedColor, 0.18) : seedColor,
      secondary: musicRed,
      tertiary: const Color(0xFF24C768),
      surface: isDark ? const Color(0xFF0B0C10) : Colors.white,
      surfaceContainerLowest: isDark ? const Color(0xFF06070A) : Colors.white,
      surfaceContainer: isDark ? const Color(0xFF151820) : const Color(0xFFF4F7FB),
      surfaceContainerHighest: isDark
          ? const Color(0xFF202430)
          : const Color(0xFFEFF5FF),
      onSurface: isDark ? Colors.white : const Color(0xFF080B12),
      onSurfaceVariant: isDark ? const Color(0xFFB0B8C6) : const Color(0xFF6F7785),
      outline: isDark ? const Color(0xFF4D5668) : const Color(0xFFD2DAE7),
      outlineVariant: isDark ? const Color(0xFF303747) : const Color(0xFFE7EDF7),
    );
  }

  /// 桌面细滚动条：常态半透明细条，hover 加粗加深；轨道全透明，
  /// 颜色统一由 scheme 派生（浅色主题取深字色 / 深色主题取浅字色），两套主题同构。
  static ScrollbarThemeData _desktopScrollbarTheme(ColorScheme scheme) {
    return ScrollbarThemeData(
      thickness: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? AppDesktopTheme.scrollbarHoverThickness
            : AppDesktopTheme.scrollbarThickness,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.hovered)
            ? scheme.onSurface.withValues(alpha: 0.55)
            : scheme.onSurface.withValues(alpha: 0.30),
      ),
      trackColor: const WidgetStatePropertyAll(Colors.transparent),
      trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
      radius: AppDesktopTheme.scrollbarRadius,
      crossAxisMargin: AppDesktopTheme.scrollbarCrossAxisMargin,
      mainAxisMargin: AppDesktopTheme.scrollbarMainAxisMargin,
      minThumbLength: AppDesktopTheme.scrollbarMinThumbLength,
    );
  }

  /// 将颜色向白色方向提亮。
  static Color _lighten(Color color, [double amount = 0.2]) {
    return Color.lerp(color, Colors.white, amount) ?? color;
  }
}

/// 桌面轻快页面转场：纯 fade（180ms），替代移动端 Material Zoom 的缩放位移。
/// 忽略 secondaryAnimation：被覆盖页保持静止，新页在其上方淡入（标准桌面 fade）。
class _FadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadePageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppDesktopTheme.pageTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
      child: child,
    );
  }
}

/// 全局滚动行为定制：
/// 1. 支持鼠标、触摸板、触控等多输入设备平滑拖拽。
/// 2. 安全构建滚动条：仅在 ScrollController 存在且唯一绑定单个 ScrollPosition 时才挂载，
///    规避嵌套 NeverScrollableScrollPhysics 或 NestedScrollView 多 Tab 场景下触发
///    RawScrollbarState._debugCheckHasValidScrollPosition 断言异常导致 IDE 意外暂停。
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final controller =
        details.controller ?? PrimaryScrollController.maybeOf(context);
    if (controller == null || controller.positions.length != 1) {
      return child;
    }
    return super.buildScrollbar(context, child, details);
  }
}
