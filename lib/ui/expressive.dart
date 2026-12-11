import 'package:flutter/material.dart';

import 'design_tokens.dart';
import 'form_factor.dart';

/// Material 3 Expressive 形状 Token。
///
/// Expressive 的形状语言不是「一个圆角配一圈组件」，而是**带方形的圆**：
/// 一个超椭圆（连续曲率）族的多个档位，随状态在档位之间「变形」。
/// 这里把族谱按用途收敛成几张常用形状：
/// - 按钮/分段选择在「按压 → 常态 → 选中」之间换档；
/// - 卡片走常态档；
/// - 底部面板 / 对话框走最大档。
///
/// 桌面形态只有三档（沿用改造前圆角，不做变形），触屏形态多出选中档与
/// 最大档。所有常量集中在 [AppRadius]，组件层只引用不重复写字面量。
abstract final class ExpressiveShape {
  /// 按钮常态：16。
  static RoundedSuperellipseBorder button() => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(AppRadius.expressiveLg),
  );

  /// 按钮按压：12（Expressive 按压态收紧）。
  static RoundedSuperellipseBorder buttonPressed() =>
      RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(AppRadius.expressiveMd),
      );

  /// 选中态（分段选择当前项、导航选中药丸）：28。
  static RoundedSuperellipseBorder selected() => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(AppRadius.expressiveXl),
  );

  /// 卡片常态：16。
  static RoundedSuperellipseBorder card() => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(AppRadius.expressiveLg),
  );

  /// 对话框：28。
  static RoundedSuperellipseBorder dialog() => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(AppRadius.expressiveXl),
  );

  /// 分段选择/标签胶囊：全圆端。
  static const StadiumBorder pill = StadiumBorder();

  /// 矩形档（桌面形态沿用，保持改造前观感）。
  static RoundedRectangleBorder rect(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
}

/// 触屏形态的 `WidgetStateProperty` 构造：按压换档、常态回弹。
///
/// 组件（按钮/卡片）内部只在状态变化时重建 `Material`，形状变化由
/// `Material` 的 `animationDuration` 平滑过渡，这里只负责选档。
WidgetStateProperty<OutlinedBorder> _morphing(
  OutlinedBorder rest,
  OutlinedBorder? pressed,
  OutlinedBorder? selected,
) {
  return WidgetStateProperty.resolveWith<OutlinedBorder>((states) {
    if (selected != null &&
        (states.contains(WidgetState.selected) ||
            states.contains(WidgetState.focused))) {
      return selected;
    }
    if (pressed != null && states.contains(WidgetState.pressed)) {
      return pressed;
    }
    return rest;
  });
}

/// Material 3 Expressive 组件样式工厂。
///
/// 统一承担三件事，主题文件（app_theme.dart）只负责接线：
/// 1. 形状变形：按压收紧、选中放大（见 [ExpressiveShape]）；
/// 2. 按压字重：Flex `LabelLarge-Emphasized` 的宽度跳变（用文 800 近似）；
/// 3. 桌面形态保留原有鼠标指针语义与圆角，触屏形态才启用变形。
abstract final class ExpressiveTheme {
  /// 统一按压字重（Expressive 的 Emphasized 变体没有独立字体文件，
  /// 用同一字族加粗到 800 近似其宽度跳变）。
  static const FontWeight emphasizedWeight = FontWeight.w800;

  static WidgetStateProperty<MouseCursor>? _desktopCursor(bool desktop) {
    if (!desktop) return null;
    return WidgetStateProperty.resolveWith<MouseCursor>(
      (states) => states.contains(WidgetState.disabled)
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
    );
  }

  /// 组合一个按钮的样式：`base`（变体基线）→ Expressive 形状/字重 → 指针。
  ///
  /// 上游 `XxxButton.styleFrom` 的 `mouseCursor` 是「disabled→某个值、
  /// any→另一个值」的两段映射（不传 enabledMouseCursor 时两段都可能是
  /// null），`ButtonStyle.merge` 又是左优先，直接 merge 会被覆盖或落空。
  /// 因此指针单独成组、以较高优先级在最后生效。
  static ButtonStyle _combine(
    ButtonStyle base, {
    required OutlinedBorder rest,
    OutlinedBorder? pressed,
    OutlinedBorder? selected,
    bool desktop = false,
    TextStyle? textStyle,
  }) {
    return base.merge(
      ButtonStyle(
        shape: desktop
            ? WidgetStatePropertyAll<OutlinedBorder>(rest)
            : _morphing(rest, pressed, selected),
        textStyle: textStyle == null
            ? null
            : WidgetStateProperty.resolveWith<TextStyle>((states) {
                if (states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.hovered)) {
                  return textStyle.copyWith(fontWeight: emphasizedWeight);
                }
                return textStyle;
              }),
      ),
    ).copyWith(mouseCursor: _desktopCursor(isDesktopPlatform));
  }

  static FilledButtonThemeData filledButton(bool desktop) {
    return FilledButtonThemeData(
      style: _combine(
        FilledButton.styleFrom(
          minimumSize: const Size(48, 44),
          textStyle: TextStyle(
            // 桌面 FilledButton 沿用 w700：DirectWrite 找 w800/w900 时会回退到
            // 日文字体 Yu Gothic（见 desktop_mouse_cursor_test）；触屏没有该
            // 字体回退问题，用 Expressive 的 Emphasized 字重 800。
            fontWeight: desktop ? FontWeight.w700 : emphasizedWeight,
            letterSpacing: desktop ? 0 : .2,
          ),
          elevation: 0,
        ),
        rest: ExpressiveShape.button(),
        pressed: ExpressiveShape.buttonPressed(),
        desktop: desktop,
      ),
    );
  }

  static ElevatedButtonThemeData elevatedButton(bool desktop) {
    return ElevatedButtonThemeData(
      style: _combine(
        ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontWeight: emphasizedWeight,
            letterSpacing: .2,
          ),
        ),
        rest: ExpressiveShape.button(),
        pressed: ExpressiveShape.buttonPressed(),
        desktop: desktop,
      ),
    );
  }

  static OutlinedButtonThemeData outlinedButton(bool desktop) {
    return OutlinedButtonThemeData(
      style: _combine(
        OutlinedButton.styleFrom(
          minimumSize: const Size(48, 44),
          textStyle: const TextStyle(
            fontWeight: emphasizedWeight,
            letterSpacing: .2,
          ),
        ),
        rest: ExpressiveShape.button(),
        pressed: ExpressiveShape.buttonPressed(),
        desktop: desktop,
      ),
    );
  }

  static TextButtonThemeData textButton(bool desktop) {
    return TextButtonThemeData(
      style: _combine(
        TextButton.styleFrom(
          minimumSize: const Size(40, 40),
          textStyle: const TextStyle(
            fontWeight: emphasizedWeight,
            letterSpacing: .1,
          ),
        ),
        rest: ExpressiveShape.button(),
        pressed: ExpressiveShape.buttonPressed(),
        desktop: desktop,
      ),
    );
  }

  /// 分段选择：整组全圆端胶囊，选中段换 28 档。
  static SegmentedButtonThemeData segmentedButton() {
    return SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: WidgetStateProperty.resolveWith<OutlinedBorder>((states) {
          if (states.contains(WidgetState.selected)) {
            return ExpressiveShape.selected();
          }
          return ExpressiveShape.button();
        }),
        textStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(fontWeight: emphasizedWeight);
          }
          return const TextStyle(fontWeight: FontWeight.w600);
        }),
      ),
    );
  }

  /// 标签：全胶囊端 + 选中加粗。
  static ChipThemeData chip(ColorScheme scheme) {
    return ChipThemeData(
      shape: ExpressiveShape.pill,
      side: BorderSide(color: scheme.outlineVariant),
      backgroundColor: scheme.surfaceContainerHigh,
      selectedColor: scheme.primaryContainer,
      labelPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      labelStyle: TextStyle(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
      secondaryLabelStyle: TextStyle(
        color: scheme.onPrimaryContainer,
        fontWeight: emphasizedWeight,
        fontSize: 14,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
  }

  /// 悬浮操作键：Expressive 的「方块圆角」FAB（28 档超椭圆）。
  /// 触屏用 primaryContainer 底，取代旧 M3 的 16 圆角直角感。
  static FloatingActionButtonThemeData fab(ColorScheme scheme) {
    return FloatingActionButtonThemeData(
      mouseCursor: _desktopCursor(isDesktopPlatform),
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      elevation: 1,
      focusElevation: 1,
      hoverElevation: 2,
      highlightElevation: 1,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(AppRadius.expressiveXl),
      ),
    );
  }

  /// 勾选：Expressive 的方圆形复选框（12 档超椭圆，取代旧 M3 的 2 档直角）。
  static CheckboxThemeData checkbox(ColorScheme scheme) {
    return CheckboxThemeData(
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(AppRadius.expressiveXs),
      ),
      side: BorderSide(color: scheme.outline, width: 1.6),
      fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return scheme.primary;
        return null;
      }),
    );
  }

  /// 单选：Expressive 的方形单选（带方形的圆，选中内部圆点放大）。
  static RadioThemeData radio(ColorScheme scheme, [bool desktop = false]) {
    return RadioThemeData(
      mouseCursor: _desktopCursor(isDesktopPlatform),
      fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return scheme.primary;
        return scheme.onSurfaceVariant;
      }),
    );
  }

  /// 进度条：Expressive 加粗（默认 4 → 6）并全圆端，圆环加粗。
  static ProgressIndicatorThemeData progressIndicator(ColorScheme scheme) {
    return ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.surfaceContainerHighest,
      linearMinHeight: 6,
      circularTrackColor: scheme.surfaceContainerHighest,
    );
  }

  /// 对话框：Expressive 的 28 档超椭圆面板 + 低表面容器。
  static DialogThemeData dialog(ColorScheme scheme) {
    return DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: ExpressiveShape.dialog(),
    );
  }

  /// 提示条：Expressive 的胶囊提示（全圆端 + 反色底）。
  static SnackBarThemeData snackBar(ColorScheme scheme) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(
        color: scheme.onInverseSurface,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      actionTextColor: scheme.inversePrimary,
      shape: const StadiumBorder(),
      elevation: 2,
    );
  }

  /// 开关：Expressive 的加粗胶囊滑轨 + 弹性回弹。
  ///
  /// 轨道高度 32（M3 默认 32）、拇指 22，整体比旧版更「胖」，
  /// 与加粗进度条、胶囊标签同一套体量语言。
  /// [desktop] 为真时仅追加桌面鼠标指针语义（桌面形态保持原有行为）。
  static SwitchThemeData switchTheme(ColorScheme scheme, [bool desktop = false]) {
    return SwitchThemeData(
      mouseCursor: _desktopCursor(isDesktopPlatform),
      thumbColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) {
          return scheme.onPrimary;
        }
        if (states.contains(WidgetState.disabled)) {
          return scheme.onSurface.withValues(alpha: .38);
        }
        return scheme.outline;
      }),
      trackColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return scheme.primary;
        if (states.contains(WidgetState.disabled)) {
          return scheme.surfaceContainerHighest.withValues(alpha: .5);
        }
        return scheme.surfaceContainerHighest;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return scheme.outline;
      }),
      trackOutlineWidth: const WidgetStatePropertyAll<double>(1.6),
      padding: const EdgeInsets.all(2),
    );
  }
}
