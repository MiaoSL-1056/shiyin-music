import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'monet_color.dart';

/// 取色来源。
enum MonetSource {
  /// 系统壁纸（Android 12+ 莫奈）。需要平台侧提供 accent 色；未提供时降级。
  systemWallpaper,

  /// 当前播放封面（每次切歌取一次，节流后落到缓存）。
  albumArt,

  /// 用户指定的一张图（相册选取）。
  userImage,

  /// 固定品牌种子色。
  brand,
}

/// Monet / 莫奈取色控制器。
///
/// 职责：
/// 1. 决定「当前用哪个种子色」——优先级：用户指定图 > 系统壁纸 > 封面 > 品牌；
/// 2. 把种子色转成两套 [ColorScheme]（亮/暗）并做**色板缓存**；
/// 3. 种子色变化时通知 UI（主题重建只发生在种子真的变了的时候）；
/// 4. 持久化用户选择（shared_preferences，沿用仓库既有持久化依赖）。
///
/// 缓存策略：
/// - 内存：`_light/_dark` 两套 ColorScheme，按 `seed.argb` 作为 key，
///   命中即直接复用，避免每次插桩重建时重复跑 HCT 量化；
/// - 磁盘：只存「种子色 + 来源 + 用户图路径」，解码后的像素不落盘
///   （图片本身由系统相册/封面缓存负责，避免我们复制一份大图）。
class MonetSchemeController extends ChangeNotifier {
  MonetSchemeController({SharedPreferences? prefs}) : _prefs = prefs;

  static MonetSchemeController? _instance;
  static MonetSchemeController get instance =>
      _instance ??= MonetSchemeController();

  static const _kEnabled = 'm3.monet.enabled';
  static const _kSource = 'm3.monet.source';
  static const _kSeed = 'm3.monet.seed';
  static const _kUserImagePath = 'm3.monet.image_path';

  SharedPreferences? _prefs;

  bool _enabled = true;
  MonetSource _source = MonetSource.systemWallpaper;

  /// 用户在「外观与个性化」里手动选的种子色（ThemeController.seedColor）。
  /// 优先级最高：一旦设置，Monet 的自动取色不再覆盖它。
  Color? _manualSeed;
  Color? _seed;
  String? _userImagePath;

  final Map<int, ColorScheme> _lightCache = <int, ColorScheme>{};
  final Map<int, ColorScheme> _darkCache = <int, ColorScheme>{};

  /// 已生效的种子色（null 表示还没取到，UI 用品牌默认色）。
  Color? get seed => _seed;

  bool get enabled => _enabled;
  MonetSource get source => _source;
  String? get userImagePath => _userImagePath;

  /// 当前应使用的种子色（含降级）。
  ///
  /// 优先级：用户手动种子色 > Monet 取色种子 > 品牌默认。
  Color get effectiveSeed {
    final manual = _manualSeed;
    if (manual != null) return manual;
    return _enabled ? (_seed ?? MonetColor.fallbackSeed) : MonetColor.fallbackSeed;
  }

  /// 设置/清除用户手动种子色（null 表示交回 Monet 自动取色）。
  void setManualSeed(Color? seed) {
    if (seed?.value == _manualSeed?.value) return;
    _manualSeed = seed;
    notifyListeners();
  }

  /// 亮色方案（带缓存）。
  ColorScheme get light => scheme(Brightness.light);

  /// 暗色方案（带缓存）。
  ColorScheme get dark => scheme(Brightness.dark);

  ColorScheme scheme(Brightness brightness) {
    final key = effectiveSeed.value;
    final cache = brightness == Brightness.dark ? _darkCache : _lightCache;
    return cache.putIfAbsent(
      key,
      () => MonetColor.schemeFromSeed(effectiveSeed, brightness: brightness),
    );
  }

  Future<void> load() async {
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_kEnabled) ?? true;
      final srcIndex = prefs.getInt(_kSource) ?? 0;
      _source = MonetSource.values[srcIndex.clamp(0, MonetSource.values.length - 1)];
      final seedValue = prefs.getInt(_kSeed);
      _seed = seedValue == null ? null : Color(seedValue);
      _userImagePath = prefs.getString(_kUserImagePath);
    } catch (_) {
      // 读盘失败保持默认，不阻断启动。
    }
    notifyListeners();
  }

  /// 用户从相册选了一张图：立刻生效并持久化。
  Future<void> setUserImage(ui.Image image) async {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bytes == null) return;
    final seed = MonetColor.seedFromPixels(
      bytes.buffer.asUint8List(),
      image.width,
      image.height,
    );
    if (seed == null) return;
    await _applySeed(seed, MonetSource.userImage);
  }

  /// 系统壁纸色（Android 12+；平台未提供时传 null 表示降级）。
  Future<void> applySystemWallpaper(List<int>? accentColors) async {
    final seed = MonetColor.fromSystemAccent(accentColors);
    if (seed == null) {
      // 系统没给：保持当前种子（若为空则用品牌色），不覆盖。
      return;
    }
    await _applySeed(seed, MonetSource.systemWallpaper);
  }

  /// 封面种子（切歌时调用，底层已做节流；同色不触发重建）。
  Future<void> applyAlbumArt(ui.Image image) async {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (bytes == null) return;
    final seed = MonetColor.seedFromPixels(
      bytes.buffer.asUint8List(),
      image.width,
      image.height,
    );
    if (seed == null || seed.value == _seed?.value) return;
    await _applySeed(seed, MonetSource.albumArt);
  }

  Future<void> _applySeed(Color seed, MonetSource source) async {
    if (seed.value == _seed?.value && source == _source) return;
    _seed = seed;
    _source = source;
    notifyListeners();
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await prefs.setInt(_kSeed, seed.value);
      await prefs.setInt(_kSource, source.index);
    } catch (_) {
      // 落盘失败不影响本次生效。
    }
  }

  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    notifyListeners();
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await prefs.setBool(_kEnabled, value);
    } catch (_) {}
  }

  /// 清空取色结果，回到品牌默认色。
  Future<void> reset() async {
    _seed = null;
    _source = MonetSource.brand;
    _userImagePath = null;
    notifyListeners();
    try {
      final prefs = _prefs ??= await SharedPreferences.getInstance();
      await prefs.remove(_kSeed);
      await prefs.remove(_kUserImagePath);
      await prefs.setInt(_kSource, MonetSource.brand.index);
    } catch (_) {}
  }
}
