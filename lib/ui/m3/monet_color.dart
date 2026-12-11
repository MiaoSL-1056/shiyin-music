import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

/// Material 3 配色由种子色生成（tonal palette 算法）。
///
/// 依赖：`material_color_utilities`（Flutter 框架自身判断 M3 色彩角色时
/// 也编译了它的相同算法；这里显式依赖同一份实现，避免两套 HCT 结果不一致）。
/// 不引入 `dynamic_color`：它 2.1.0 起依赖 `material_ui` 新包，与本仓库
/// 仍在用的 `flutter/material.dart` 版本线冲突（见交付文档「依赖说明」）。
abstract final class MonetColor {
  /// M3 默认种子色（品牌主色候选，不是直接用色）。
  static const Color fallbackSeed = Color(0xFF006493);

  /// 用一个种子色生成完整 M3 ColorScheme。
  ///
  /// [brightness] 决定色板亮度；[variant] 控制色板生成风格，
  /// 默认 [DynamicSchemeVariant.content]（与 Android 12 Monet 的
  /// 「取色保真」一致）。
  static ColorScheme schemeFromSeed(
    Color seed, {
    Brightness brightness = Brightness.light,
    DynamicSchemeVariant variant = DynamicSchemeVariant.content,
    double contrastLevel = 0.0,
  }) {
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: variant,
      contrastLevel: contrastLevel,
    );
  }

  /// 从任意图片中提取「莫奈」种子色。
  ///
  /// 算法（与 Android 系统取色的量化/选色思路一致）：
  /// 1. 缩到 64×64 的直方图采样（每像素量化到 6 级/通道 → 最多 216 桶）；
  /// 2. 剔除过亮/过暗/无彩色（饱和度太低）的桶——它们做种子会得到发灰或
  ///    发黑的调色板，与「取壁纸情绪色」的目标不符；
  /// 3. 在保留桶里取权重最高的色（按出现次数 × 饱和度加权），
  ///    再把该色经 HCT 规范化到 tone 40 附近的种子，避免极亮/极暗种子
  ///    在暗色模式下压不出对比度。
  ///
  /// 输入是已解码的像素（RGBA8888）。纯 Dart 实现，不依赖插件：
  /// 在 Android 上取壁纸缩略图 / 封面缩略图时都走这条纯函数。
  static Color? seedFromPixels(
    Uint8List rgba,
    int width,
    int height, {
    int sampleSide = 64,
  }) {
    if (width <= 0 || height <= 0 || rgba.length < width * height * 4) {
      return null;
    }
    final hist = <int, _Bucket>{};
    final stepX = math.max(1, width ~/ sampleSide);
    final stepY = math.max(1, height ~/ sampleSide);
    for (var y = 0; y < height; y += stepY) {
      for (var x = 0; x < width; x += stepX) {
        final i = (y * width + x) * 4;
        final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2], a = rgba[i + 3];
        if (a < 128) continue;
        final key = ((r >> 5) << 6) | ((g >> 5) << 3) | (b >> 5);
        final bucket = hist.putIfAbsent(key, () => _Bucket());
        bucket.add(r, g, b);
      }
    }
    if (hist.isEmpty) return null;

    _Bucket? best;
    var bestScore = -1.0;
    for (final bucket in hist.values) {
      final c = bucket.average();
      final hsv = HSVColor.fromColor(c);
      // 亮度极端的色在深色模式会压到无对比；无彩色（灰/白/黑）取出来等于没取。
      if (hsv.value < 0.12 || hsv.value > 0.94) continue;
      if (hsv.saturation < 0.10) continue;
      final score = bucket.count * (0.45 + hsv.saturation);
      if (score > bestScore) {
        bestScore = score;
        best = bucket;
      }
    }
    if (best == null) return null;

    final raw = best.average();
    // 用 HCT 把种子规范化：保留色相与彩度，把亮度钉在 tone 40
    // （M3 种子色的标准建议取法），保证亮/暗两套主题都能生成有对比的色板。
    final hct = Hct.fromInt(raw.value);
    return Color(
      Hct.from(hct.hue, math.max(hct.chroma, 24), 40).toInt(),
    );
  }

  /// 系统「莫奈」壁纸主色。
  ///
  /// Android 12+ 的系统 API 是 `WallpaperManager.getColors()` 里返回的
  /// `system_accent1_500`（一个 ARGB 整数）。本仓库没有原生插件读取它，
  /// 因此由上层（[MonetSchemeController]）先向平台能力注册源：
  /// 平台没给值、或系统版本低于 12 时返回 null，上层降级到
  /// 「封面种子色 → 用户指定图 → 品牌默认种子色」。
  ///
  /// 这里只定义接口形状，不编造未安装的原生依赖。
  static Color? fromSystemAccent(List<int>? systemColors) {
    if (systemColors == null || systemColors.isEmpty) return null;
    return Color(systemColors.first);
  }
}

class _Bucket {
  int count = 0;
  int r = 0, g = 0, b = 0;

  void add(int rr, int gg, int bb) {
    count++;
    r += rr;
    g += gg;
    b += bb;
  }

  Color average() => Color.fromARGB(
        255,
        (r / count).round(),
        (g / count).round(),
        (b / count).round(),
      );
}
