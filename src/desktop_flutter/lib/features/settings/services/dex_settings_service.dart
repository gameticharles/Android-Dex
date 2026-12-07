import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:adb_device_manager/core/adb/adb_device_scanner.dart';

class DexSettingsConfig {
  // Display & UI
  final bool darkMode;
  final bool glassEffects;
  final double blurIntensity;
  final double surfaceTransparency;
  final double itemRounding;
  final int accentColor;
  final String displaySize;
  final double fontSizeScale;

  // Language & Font
  final String selectedLanguage;
  final String selectedFont;

  // Wallpaper & Desktop
  final int selectedWallpaperIdx;
  final String wallpaperUrl;
  final bool isCustomWallpaper;
  final double darknessOverlay;
  final String desktopGridSize;
  final bool showDesktopShortcuts;
  final bool autoHideTaskbar;

  // Scrcpy & Mirroring Engine
  final String appOpeningMode;
  final String appLaunchMode;
  final String videoEncoder;
  final String scrcpyBitrate;
  final String scrcpyMaxResolution;
  final int scrcpyMaxFps;
  final bool turnScreenOffOnMirror;
  final bool stayAwakeOnMirror;
  final bool forwardAudio;
  final String streamPerformancePreset;
  final bool streamHardwareAcceleration;
  final bool autoMutePhoneOnDex;

  // Clipboard Flow
  final bool syncClipboard;
  final bool androidToLinux;
  final bool linuxToAndroid;
  final bool saveImagesAuto;
  final bool autoOpenLinks;
  final bool clipboardPreview;
  final int clipboardMaxHistory;

  // Paired Devices
  final bool autoConnectKnownDevices;

  // Audio & Sound System
  final double masterVolume;
  final double mediaVolume;
  final double ringVolume;
  final double notificationVolume;
  final double alarmVolume;
  final double callVolume;
  final String audioOutputTarget;
  final String soundProfile;

  // Connected Android Device Controls
  final int deviceScreenTimeout; // in milliseconds (e.g. 60000 = 1 min)
  final int deviceDisplayDensity; // DPI (0 = default/native)
  final bool deviceStayAwakePlugged;
  final int devicePointerSpeed; // -7 to +7
  final bool deviceShowTouches;
  final bool devicePointerLocation;
  final bool deviceBatterySaver;
  final bool deviceProtectBattery;
  final bool deviceHapticFeedback;
  final bool deviceForceDesktopMode;
  final double deviceAnimationScale; // 0.0 to 2.0

  // DEX Taskbar & Window Management
  final String taskbarPosition; // 'Bottom', 'Top', 'Left', 'Right'
  final double taskbarIconSize; // 36, 42, 48
  final bool clockFormat24h;
  final bool showClockSeconds;
  final bool showSystemTrayWidgets;
  final bool windowSnappingEnabled;
  final bool windowSnapGhostPreview;
  final bool naturalScrolling;

  const DexSettingsConfig({
    this.darkMode = true,
    this.glassEffects = true,
    this.blurIntensity = 0.75,
    this.surfaceTransparency = 0.16,
    this.itemRounding = 0.08,
    this.accentColor = 0xFF6366F1,
    this.displaySize = 'Default Screen',
    this.fontSizeScale = 1.0,
    this.selectedLanguage = 'English',
    this.selectedFont = 'Default',
    this.selectedWallpaperIdx = 0,
    this.wallpaperUrl =
        'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
    this.isCustomWallpaper = false,
    this.darknessOverlay = 0.0,
    this.desktopGridSize = '5x5',
    this.showDesktopShortcuts = true,
    this.autoHideTaskbar = false,
    this.appOpeningMode = 'Default opening',
    this.appLaunchMode = 'Resizable APP mode',
    this.videoEncoder = 'Auto',
    this.scrcpyBitrate = '8M',
    this.scrcpyMaxResolution = '1080',
    this.scrcpyMaxFps = 60,
    this.turnScreenOffOnMirror = false,
    this.stayAwakeOnMirror = true,
    this.forwardAudio = true,
    this.streamPerformancePreset = 'Balanced 60 FPS',
    this.streamHardwareAcceleration = true,
    this.autoMutePhoneOnDex = false,
    this.syncClipboard = true,
    this.androidToLinux = true,
    this.linuxToAndroid = true,
    this.saveImagesAuto = true,
    this.autoOpenLinks = false,
    this.clipboardPreview = true,
    this.clipboardMaxHistory = 30,
    this.autoConnectKnownDevices = true,
    this.masterVolume = 0.80,
    this.mediaVolume = 0.75,
    this.ringVolume = 0.80,
    this.notificationVolume = 0.70,
    this.alarmVolume = 0.65,
    this.callVolume = 0.85,
    this.audioOutputTarget = 'Android Speaker',
    this.soundProfile = 'Sound',
    this.deviceScreenTimeout = 60000,
    this.deviceDisplayDensity = 0,
    this.deviceStayAwakePlugged = true,
    this.devicePointerSpeed = 0,
    this.deviceShowTouches = false,
    this.devicePointerLocation = false,
    this.deviceBatterySaver = false,
    this.deviceProtectBattery = false,
    this.deviceHapticFeedback = true,
    this.deviceForceDesktopMode = false,
    this.deviceAnimationScale = 1.0,
    this.taskbarPosition = 'Bottom',
    this.taskbarIconSize = 42.0,
    this.clockFormat24h = false,
    this.showClockSeconds = false,
    this.showSystemTrayWidgets = true,
    this.windowSnappingEnabled = true,
    this.windowSnapGhostPreview = true,
    this.naturalScrolling = false,
  });

  /// Calculate effective desktop scale factor
  double get scaleFactor {
    switch (displaySize) {
      case 'Very Small Screen':
        return 0.85;
      case 'Small Screen':
        return 0.92;
      case 'Large Screen':
        return 1.10;
      case 'Very Large Screen':
        return 1.20;
      case 'Default Screen':
      default:
        return 1.0;
    }
  }

  /// Calculate effective corner radius for widgets/cards
  double get effectiveBorderRadius => 4.0 + (itemRounding * 24.0);

  /// Calculate effective blur sigma
  double get effectiveBlurSigma =>
      glassEffects ? (blurIntensity * 30.0).clamp(4.0, 36.0) : 0.0;

  /// Calculate effective surface opacity
  double get effectiveSurfaceAlpha =>
      glassEffects ? (0.45 + (1.0 - surfaceTransparency) * 0.5).clamp(0.2, 0.98) : 0.96;

  Color get activeAccentColor => Color(accentColor);

  DexSettingsConfig copyWith({
    bool? darkMode,
    bool? glassEffects,
    double? blurIntensity,
    double? surfaceTransparency,
    double? itemRounding,
    int? accentColor,
    String? displaySize,
    double? fontSizeScale,
    String? selectedLanguage,
    String? selectedFont,
    int? selectedWallpaperIdx,
    String? wallpaperUrl,
    bool? isCustomWallpaper,
    double? darknessOverlay,
    String? desktopGridSize,
    bool? showDesktopShortcuts,
    bool? autoHideTaskbar,
    String? appOpeningMode,
    String? appLaunchMode,
    String? videoEncoder,
    String? scrcpyBitrate,
    String? scrcpyMaxResolution,
    int? scrcpyMaxFps,
    bool? turnScreenOffOnMirror,
    bool? stayAwakeOnMirror,
    bool? forwardAudio,
    String? streamPerformancePreset,
    bool? streamHardwareAcceleration,
    bool? autoMutePhoneOnDex,
    bool? syncClipboard,
    bool? androidToLinux,
    bool? linuxToAndroid,
    bool? saveImagesAuto,
    bool? autoOpenLinks,
    bool? clipboardPreview,
    int? clipboardMaxHistory,
    bool? autoConnectKnownDevices,
    double? masterVolume,
    double? mediaVolume,
    double? ringVolume,
    double? notificationVolume,
    double? alarmVolume,
    double? callVolume,
    String? audioOutputTarget,
    String? soundProfile,
    int? deviceScreenTimeout,
    int? deviceDisplayDensity,
    bool? deviceStayAwakePlugged,
    int? devicePointerSpeed,
    bool? deviceShowTouches,
    bool? devicePointerLocation,
    bool? deviceBatterySaver,
    bool? deviceProtectBattery,
    bool? deviceHapticFeedback,
    bool? deviceForceDesktopMode,
    double? deviceAnimationScale,
    String? taskbarPosition,
    double? taskbarIconSize,
    bool? clockFormat24h,
    bool? showClockSeconds,
    bool? showSystemTrayWidgets,
    bool? windowSnappingEnabled,
    bool? windowSnapGhostPreview,
    bool? naturalScrolling,
  }) {
    return DexSettingsConfig(
      darkMode: darkMode ?? this.darkMode,
      glassEffects: glassEffects ?? this.glassEffects,
      blurIntensity: blurIntensity ?? this.blurIntensity,
      surfaceTransparency: surfaceTransparency ?? this.surfaceTransparency,
      itemRounding: itemRounding ?? this.itemRounding,
      accentColor: accentColor ?? this.accentColor,
      displaySize: displaySize ?? this.displaySize,
      fontSizeScale: fontSizeScale ?? this.fontSizeScale,
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      selectedFont: selectedFont ?? this.selectedFont,
      selectedWallpaperIdx: selectedWallpaperIdx ?? this.selectedWallpaperIdx,
      wallpaperUrl: wallpaperUrl ?? this.wallpaperUrl,
      isCustomWallpaper: isCustomWallpaper ?? this.isCustomWallpaper,
      darknessOverlay: darknessOverlay ?? this.darknessOverlay,
      desktopGridSize: desktopGridSize ?? this.desktopGridSize,
      showDesktopShortcuts: showDesktopShortcuts ?? this.showDesktopShortcuts,
      autoHideTaskbar: autoHideTaskbar ?? this.autoHideTaskbar,
      appOpeningMode: appOpeningMode ?? this.appOpeningMode,
      appLaunchMode: appLaunchMode ?? this.appLaunchMode,
      videoEncoder: videoEncoder ?? this.videoEncoder,
      scrcpyBitrate: scrcpyBitrate ?? this.scrcpyBitrate,
      scrcpyMaxResolution: scrcpyMaxResolution ?? this.scrcpyMaxResolution,
      scrcpyMaxFps: scrcpyMaxFps ?? this.scrcpyMaxFps,
      turnScreenOffOnMirror: turnScreenOffOnMirror ?? this.turnScreenOffOnMirror,
      stayAwakeOnMirror: stayAwakeOnMirror ?? this.stayAwakeOnMirror,
      forwardAudio: forwardAudio ?? this.forwardAudio,
      streamPerformancePreset:
          streamPerformancePreset ?? this.streamPerformancePreset,
      streamHardwareAcceleration:
          streamHardwareAcceleration ?? this.streamHardwareAcceleration,
      autoMutePhoneOnDex: autoMutePhoneOnDex ?? this.autoMutePhoneOnDex,
      syncClipboard: syncClipboard ?? this.syncClipboard,
      androidToLinux: androidToLinux ?? this.androidToLinux,
      linuxToAndroid: linuxToAndroid ?? this.linuxToAndroid,
      saveImagesAuto: saveImagesAuto ?? this.saveImagesAuto,
      autoOpenLinks: autoOpenLinks ?? this.autoOpenLinks,
      clipboardPreview: clipboardPreview ?? this.clipboardPreview,
      clipboardMaxHistory: clipboardMaxHistory ?? this.clipboardMaxHistory,
      autoConnectKnownDevices:
          autoConnectKnownDevices ?? this.autoConnectKnownDevices,
      masterVolume: masterVolume ?? this.masterVolume,
      mediaVolume: mediaVolume ?? this.mediaVolume,
      ringVolume: ringVolume ?? this.ringVolume,
      notificationVolume: notificationVolume ?? this.notificationVolume,
      alarmVolume: alarmVolume ?? this.alarmVolume,
      callVolume: callVolume ?? this.callVolume,
      audioOutputTarget: audioOutputTarget ?? this.audioOutputTarget,
      soundProfile: soundProfile ?? this.soundProfile,
      deviceScreenTimeout: deviceScreenTimeout ?? this.deviceScreenTimeout,
      deviceDisplayDensity: deviceDisplayDensity ?? this.deviceDisplayDensity,
      deviceStayAwakePlugged:
          deviceStayAwakePlugged ?? this.deviceStayAwakePlugged,
      devicePointerSpeed: devicePointerSpeed ?? this.devicePointerSpeed,
      deviceShowTouches: deviceShowTouches ?? this.deviceShowTouches,
      devicePointerLocation:
          devicePointerLocation ?? this.devicePointerLocation,
      deviceBatterySaver: deviceBatterySaver ?? this.deviceBatterySaver,
      deviceProtectBattery: deviceProtectBattery ?? this.deviceProtectBattery,
      deviceHapticFeedback: deviceHapticFeedback ?? this.deviceHapticFeedback,
      deviceForceDesktopMode:
          deviceForceDesktopMode ?? this.deviceForceDesktopMode,
      deviceAnimationScale: deviceAnimationScale ?? this.deviceAnimationScale,
      taskbarPosition: taskbarPosition ?? this.taskbarPosition,
      taskbarIconSize: taskbarIconSize ?? this.taskbarIconSize,
      clockFormat24h: clockFormat24h ?? this.clockFormat24h,
      showClockSeconds: showClockSeconds ?? this.showClockSeconds,
      showSystemTrayWidgets:
          showSystemTrayWidgets ?? this.showSystemTrayWidgets,
      windowSnappingEnabled:
          windowSnappingEnabled ?? this.windowSnappingEnabled,
      windowSnapGhostPreview:
          windowSnapGhostPreview ?? this.windowSnapGhostPreview,
      naturalScrolling: naturalScrolling ?? this.naturalScrolling,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'darkMode': darkMode,
      'glassEffects': glassEffects,
      'blurIntensity': blurIntensity,
      'surfaceTransparency': surfaceTransparency,
      'itemRounding': itemRounding,
      'accentColor': accentColor,
      'displaySize': displaySize,
      'fontSizeScale': fontSizeScale,
      'selectedLanguage': selectedLanguage,
      'selectedFont': selectedFont,
      'selectedWallpaperIdx': selectedWallpaperIdx,
      'wallpaperUrl': wallpaperUrl,
      'isCustomWallpaper': isCustomWallpaper,
      'darknessOverlay': darknessOverlay,
      'desktopGridSize': desktopGridSize,
      'showDesktopShortcuts': showDesktopShortcuts,
      'autoHideTaskbar': autoHideTaskbar,
      'appOpeningMode': appOpeningMode,
      'appLaunchMode': appLaunchMode,
      'videoEncoder': videoEncoder,
      'scrcpyBitrate': scrcpyBitrate,
      'scrcpyMaxResolution': scrcpyMaxResolution,
      'scrcpyMaxFps': scrcpyMaxFps,
      'turnScreenOffOnMirror': turnScreenOffOnMirror,
      'stayAwakeOnMirror': stayAwakeOnMirror,
      'forwardAudio': forwardAudio,
      'streamPerformancePreset': streamPerformancePreset,
      'streamHardwareAcceleration': streamHardwareAcceleration,
      'autoMutePhoneOnDex': autoMutePhoneOnDex,
      'syncClipboard': syncClipboard,
      'androidToLinux': androidToLinux,
      'linuxToAndroid': linuxToAndroid,
      'saveImagesAuto': saveImagesAuto,
      'autoOpenLinks': autoOpenLinks,
      'clipboardPreview': clipboardPreview,
      'clipboardMaxHistory': clipboardMaxHistory,
      'autoConnectKnownDevices': autoConnectKnownDevices,
      'masterVolume': masterVolume,
      'mediaVolume': mediaVolume,
      'ringVolume': ringVolume,
      'notificationVolume': notificationVolume,
      'alarmVolume': alarmVolume,
      'callVolume': callVolume,
      'audioOutputTarget': audioOutputTarget,
      'soundProfile': soundProfile,
      'deviceScreenTimeout': deviceScreenTimeout,
      'deviceDisplayDensity': deviceDisplayDensity,
      'deviceStayAwakePlugged': deviceStayAwakePlugged,
      'devicePointerSpeed': devicePointerSpeed,
      'deviceShowTouches': deviceShowTouches,
      'devicePointerLocation': devicePointerLocation,
      'deviceBatterySaver': deviceBatterySaver,
      'deviceProtectBattery': deviceProtectBattery,
      'deviceHapticFeedback': deviceHapticFeedback,
      'deviceForceDesktopMode': deviceForceDesktopMode,
      'deviceAnimationScale': deviceAnimationScale,
      'taskbarPosition': taskbarPosition,
      'taskbarIconSize': taskbarIconSize,
      'clockFormat24h': clockFormat24h,
      'showClockSeconds': showClockSeconds,
      'showSystemTrayWidgets': showSystemTrayWidgets,
      'windowSnappingEnabled': windowSnappingEnabled,
      'windowSnapGhostPreview': windowSnapGhostPreview,
      'naturalScrolling': naturalScrolling,
    };
  }

  factory DexSettingsConfig.fromJson(Map<String, dynamic> json) {
    return DexSettingsConfig(
      darkMode: json['darkMode'] as bool? ?? true,
      glassEffects: json['glassEffects'] as bool? ?? true,
      blurIntensity: (json['blurIntensity'] as num?)?.toDouble() ?? 0.75,
      surfaceTransparency:
          (json['surfaceTransparency'] as num?)?.toDouble() ?? 0.16,
      itemRounding: (json['itemRounding'] as num?)?.toDouble() ?? 0.08,
      accentColor: json['accentColor'] as int? ?? 0xFF6366F1,
      displaySize: json['displaySize'] as String? ?? 'Default Screen',
      fontSizeScale: (json['fontSizeScale'] as num?)?.toDouble() ?? 1.0,
      selectedLanguage: json['selectedLanguage'] as String? ?? 'English',
      selectedFont: json['selectedFont'] as String? ?? 'Default',
      selectedWallpaperIdx: json['selectedWallpaperIdx'] as int? ?? 0,
      wallpaperUrl: json['wallpaperUrl'] as String? ??
          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
      isCustomWallpaper: json['isCustomWallpaper'] as bool? ?? false,
      darknessOverlay: (json['darknessOverlay'] as num?)?.toDouble() ?? 0.0,
      desktopGridSize: json['desktopGridSize'] as String? ?? '5x5',
      showDesktopShortcuts: json['showDesktopShortcuts'] as bool? ?? true,
      autoHideTaskbar: json['autoHideTaskbar'] as bool? ?? false,
      appOpeningMode: json['appOpeningMode'] as String? ?? 'Default opening',
      appLaunchMode: json['appLaunchMode'] as String? ?? 'Resizable APP mode',
      videoEncoder: json['videoEncoder'] as String? ?? 'Auto',
      scrcpyBitrate: json['scrcpyBitrate'] as String? ?? '8M',
      scrcpyMaxResolution: json['scrcpyMaxResolution'] as String? ?? '1080',
      scrcpyMaxFps: json['scrcpyMaxFps'] as int? ?? 60,
      turnScreenOffOnMirror: json['turnScreenOffOnMirror'] as bool? ?? false,
      stayAwakeOnMirror: json['stayAwakeOnMirror'] as bool? ?? true,
      forwardAudio: json['forwardAudio'] as bool? ?? true,
      streamPerformancePreset:
          json['streamPerformancePreset'] as String? ?? 'Balanced 60 FPS',
      streamHardwareAcceleration:
          json['streamHardwareAcceleration'] as bool? ?? true,
      autoMutePhoneOnDex: json['autoMutePhoneOnDex'] as bool? ?? false,
      syncClipboard: json['syncClipboard'] as bool? ?? true,
      androidToLinux: json['androidToLinux'] as bool? ?? true,
      linuxToAndroid: json['linuxToAndroid'] as bool? ?? true,
      saveImagesAuto: json['saveImagesAuto'] as bool? ?? true,
      autoOpenLinks: json['autoOpenLinks'] as bool? ?? false,
      clipboardPreview: json['clipboardPreview'] as bool? ?? true,
      clipboardMaxHistory: json['clipboardMaxHistory'] as int? ?? 30,
      autoConnectKnownDevices:
          json['autoConnectKnownDevices'] as bool? ?? true,
      masterVolume: (json['masterVolume'] as num?)?.toDouble() ?? 0.80,
      mediaVolume: (json['mediaVolume'] as num?)?.toDouble() ?? 0.75,
      ringVolume: (json['ringVolume'] as num?)?.toDouble() ?? 0.80,
      notificationVolume:
          (json['notificationVolume'] as num?)?.toDouble() ?? 0.70,
      alarmVolume: (json['alarmVolume'] as num?)?.toDouble() ?? 0.65,
      callVolume: (json['callVolume'] as num?)?.toDouble() ?? 0.85,
      audioOutputTarget:
          json['audioOutputTarget'] as String? ?? 'Android Speaker',
      soundProfile: json['soundProfile'] as String? ?? 'Sound',
      deviceScreenTimeout: json['deviceScreenTimeout'] as int? ?? 60000,
      deviceDisplayDensity: json['deviceDisplayDensity'] as int? ?? 0,
      deviceStayAwakePlugged:
          json['deviceStayAwakePlugged'] as bool? ?? true,
      devicePointerSpeed: json['devicePointerSpeed'] as int? ?? 0,
      deviceShowTouches: json['deviceShowTouches'] as bool? ?? false,
      devicePointerLocation:
          json['devicePointerLocation'] as bool? ?? false,
      deviceBatterySaver: json['deviceBatterySaver'] as bool? ?? false,
      deviceProtectBattery: json['deviceProtectBattery'] as bool? ?? false,
      deviceHapticFeedback: json['deviceHapticFeedback'] as bool? ?? true,
      deviceForceDesktopMode:
          json['deviceForceDesktopMode'] as bool? ?? false,
      deviceAnimationScale:
          (json['deviceAnimationScale'] as num?)?.toDouble() ?? 1.0,
      taskbarPosition: json['taskbarPosition'] as String? ?? 'Bottom',
      taskbarIconSize: (json['taskbarIconSize'] as num?)?.toDouble() ?? 42.0,
      clockFormat24h: json['clockFormat24h'] as bool? ?? false,
      showClockSeconds: json['showClockSeconds'] as bool? ?? false,
      showSystemTrayWidgets:
          json['showSystemTrayWidgets'] as bool? ?? true,
      windowSnappingEnabled:
          json['windowSnappingEnabled'] as bool? ?? true,
      windowSnapGhostPreview:
          json['windowSnapGhostPreview'] as bool? ?? true,
      naturalScrolling: json['naturalScrolling'] as bool? ?? false,
    );
  }
}

class DexSettingsService {
  static final ValueNotifier<DexSettingsConfig> notifier =
      ValueNotifier(const DexSettingsConfig());

  static File get _configFile {
    final home = Platform.environment['HOME'] ?? '.';
    return File(path.join(home, '.dex_settings.json'));
  }

  /// Initialize settings from disk persistence
  static Future<void> init() async {
    try {
      final file = _configFile;
      if (await file.exists()) {
        final content = await file.readAsString();
        final jsonMap = jsonDecode(content);
        if (jsonMap is Map<String, dynamic>) {
          notifier.value = DexSettingsConfig.fromJson(jsonMap);
        }
      }
    } catch (_) {}
  }

  /// Update current settings and persist to disk
  static Future<void> update(DexSettingsConfig newConfig) async {
    notifier.value = newConfig;
    try {
      final file = _configFile;
      await file.writeAsString(jsonEncode(newConfig.toJson()));
    } catch (_) {}
  }

  /// Reset settings to factory defaults and persist
  static Future<void> resetToDefaults() async {
    const defaultConfig = DexSettingsConfig();
    await update(defaultConfig);
  }

  // ==========================================
  // REAL-TIME ADB DEVICE CONTROL EXECUTION
  // ==========================================

  static Future<bool> applyDeviceScreenTimeout(int ms) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'system', 'screen_off_timeout', '$ms']));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDeviceDensity(int dpi) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      if (dpi <= 0) {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['shell', 'wm', 'density', 'reset']));
      } else {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['shell', 'wm', 'density', '$dpi']));
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDeviceStayAwake(bool enable) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      final val = enable ? '7' : '0'; // 7 = AC, USB, Wireless charging
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'global', 'stay_on_while_plugged_in', val]));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDevicePointerSpeed(int speed) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      final clamped = speed.clamp(-7, 7);
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'system', 'pointer_speed', '$clamped']));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDeviceShowTouches(bool enable) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'system', 'show_touches', enable ? '1' : '0']));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDevicePointerLocation(bool enable) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'system', 'pointer_location', enable ? '1' : '0']));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDeviceBatterySaver(bool enable) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'global', 'low_power', enable ? '1' : '0']));
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'cmd', 'power', 'set-mode', enable ? '1' : '0']));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDeviceHapticFeedback(bool enable) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'system', 'haptic_feedback_enabled', enable ? '1' : '0']));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDeviceAnimationScale(double scale) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      final str = scale.toStringAsFixed(1);
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'global', 'window_animation_scale', str]));
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'global', 'transition_animation_scale', str]));
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'global', 'animator_duration_scale', str]));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> applyDeviceForceDesktopMode(bool enable) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      final flag = enable ? '1' : '0';
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'global', 'force_desktop_mode_on_external_displays', flag]));
      await Process.run(adb,
          AdbDeviceScanner.getAdbArgs(['shell', 'settings', 'put', 'global', 'enable_freeform_support', flag]));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> rebootDevice(String mode) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      if (mode == 'recovery') {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['reboot', 'recovery']));
      } else if (mode == 'bootloader') {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['reboot', 'bootloader']));
      } else if (mode == 'systemui') {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['shell', 'pkill', '-f', 'com.android.systemui']));
      } else {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['reboot']));
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> wakeOrLockScreen(bool lock) async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      if (lock) {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['shell', 'input', 'keyevent', '26'])); // Power
      } else {
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['shell', 'input', 'keyevent', '224'])); // Wake
        await Process.run(adb, AdbDeviceScanner.getAdbArgs(['shell', 'wm', 'dismiss-keyguard']));
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<int> grantAllCompanionPermissions() async {
    const pkg = 'com.androiddex.companion';
    const permissions = [
      'android.permission.READ_CONTACTS',
      'android.permission.WRITE_CONTACTS',
      'android.permission.READ_CALL_LOG',
      'android.permission.READ_PHONE_STATE',
      'android.permission.CALL_PHONE',
      'android.permission.READ_SMS',
      'android.permission.SEND_SMS',
      'android.permission.POST_NOTIFICATIONS',
      'android.permission.READ_MEDIA_IMAGES',
      'android.permission.READ_MEDIA_AUDIO',
      'android.permission.READ_EXTERNAL_STORAGE',
      'android.permission.ANSWER_PHONE_CALLS',
    ];

    int grantedCount = 0;
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      for (final perm in permissions) {
        final res = await Process.run(
            adb, AdbDeviceScanner.getAdbArgs(['shell', 'pm', 'grant', pkg, perm]));
        if (res.exitCode == 0) grantedCount++;
      }
    } catch (_) {}
    return grantedCount;
  }
}
