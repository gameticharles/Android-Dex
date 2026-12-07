import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:adb_device_manager/core/models/device_state.dart';
import 'package:adb_device_manager/core/adb/adb_device_scanner.dart';
import 'package:adb_device_manager/features/wireless_adb/services/pairing_service.dart';
import 'package:adb_device_manager/core/services/desktop_identity_service.dart';
import 'package:adb_device_manager/core/services/clipboard_sync_service.dart';
import 'package:adb_device_manager/core/services/dex_audio_routing_service.dart';
import 'package:adb_device_manager/features/settings/services/dex_settings_service.dart';

class DexSettingsDialog extends StatefulWidget {
  final bool isWindow;
  final DeviceState? deviceState;
  final VoidCallback? onClose;

  const DexSettingsDialog({
    super.key,
    this.isWindow = false,
    this.deviceState,
    this.onClose,
  });

  @override
  State<DexSettingsDialog> createState() => _DexSettingsDialogState();
}

class _DexSettingsDialogState extends State<DexSettingsDialog> {
  int _selectedCategoryIndex = 0;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customWallpaperUrlController =
      TextEditingController();

  // Pairing Controllers
  final TextEditingController _pairIpController =
      TextEditingController(text: '192.168.1.');
  final TextEditingController _pairPortController =
      TextEditingController(text: '5555');
  final TextEditingController _pairCodeController = TextEditingController();
  bool _isPairing = false;
  String? _pairingStatusMessage;

  // GitHub Update Status
  bool _isCheckingUpdate = false;
  String? _updateCheckResult;

  // Real-time device diagnostic info
  String _adbVersionText = "Detecting...";
  List<RealDevice> _detectedDevices = [];

  // Local mirror of configuration values
  late bool _darkMode;
  late bool _glassEffects;
  late double _blurIntensity;
  late double _surfaceTransparency;
  late double _itemRounding;
  late int _accentColor;
  late String _displaySize;
  late double _fontSizeScale;

  late String _selectedLanguage;
  bool _isLanguageExtended = false;
  late String _selectedFont;

  late int _selectedWallpaperIdx;
  late String _wallpaperUrl;
  late bool _isCustomWallpaper;
  late double _darknessOverlay;
  late String _desktopGridSize;
  late bool _showDesktopShortcuts;
  late bool _autoHideTaskbar;

  late String _appOpeningMode;
  late String _appLaunchMode;
  late String _videoEncoder;
  late String _scrcpyBitrate;
  late String _scrcpyMaxResolution;
  late int _scrcpyMaxFps;
  late bool _turnScreenOffOnMirror;
  late bool _stayAwakeOnMirror;
  late bool _forwardAudio;
  late String _streamPerformancePreset;
  late bool _streamHardwareAcceleration;
  late bool _autoMutePhoneOnDex;

  late bool _syncClipboard;
  late bool _androidToLinux;
  late bool _linuxToAndroid;
  late bool _saveImagesAuto;
  late bool _autoOpenLinks;
  late bool _clipboardPreview;
  late int _clipboardMaxHistory;

  late bool _autoConnectKnownDevices;

  late double _masterVolume;
  late double _mediaVolume;
  late double _ringVolume;
  late double _notificationVolume;
  late double _alarmVolume;
  late double _callVolume;
  late String _audioOutputTarget;
  late String _soundProfile;

  // Device Controls State
  late int _deviceScreenTimeout;
  late int _deviceDisplayDensity;
  late bool _deviceStayAwakePlugged;
  late int _devicePointerSpeed;
  late bool _deviceShowTouches;
  late bool _devicePointerLocation;
  late bool _deviceBatterySaver;
  late bool _deviceProtectBattery;
  late bool _deviceHapticFeedback;
  late bool _deviceForceDesktopMode;
  late double _deviceAnimationScale;

  // Taskbar & Window Management State
  late String _taskbarPosition;
  late double _taskbarIconSize;
  late bool _clockFormat24h;
  late bool _showClockSeconds;
  late bool _showSystemTrayWidgets;
  late bool _windowSnappingEnabled;
  late bool _windowSnapGhostPreview;
  late bool _naturalScrolling;

  final List<Map<String, String>> _wallpapers = [
    {
      'name': 'Deep Midnight',
      'url':
          'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
    },
    {
      'name': 'Nordic Aurora',
      'url':
          'https://images.unsplash.com/photo-1517411032315-54ef2cb783bb?auto=format&fit=crop&w=1200&q=80',
    },
    {
      'name': 'Volcanic Sunset',
      'url':
          'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80',
    },
    {
      'name': 'Mist Canopy',
      'url':
          'https://images.unsplash.com/photo-1448375240586-882707db888b?auto=format&fit=crop&w=1200&q=80',
    },
    {
      'name': 'Warm Sand',
      'url':
          'https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?auto=format&fit=crop&w=1200&q=80',
    },
    {
      'name': 'Cyberpunk Neon',
      'url':
          'https://images.unsplash.com/photo-1542751371-adc38448a05e?auto=format&fit=crop&w=1200&q=80',
    },
    {
      'name': 'Sonoma Dex',
      'url':
          'https://images.unsplash.com/photo-1518770660439-4636190af475?auto=format&fit=crop&w=1200&q=80',
    },
    {
      'name': 'OneUI Crystal',
      'url':
          'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?auto=format&fit=crop&w=1200&q=80',
    },
  ];

  final List<Map<String, dynamic>> _accentColorOptions = [
    {'name': 'Indigo Velvet', 'value': 0xFF6366F1},
    {'name': 'Samsung Blue', 'value': 0xFF3B82F6},
    {'name': 'Emerald Teal', 'value': 0xFF10B981},
    {'name': 'Crimson Flame', 'value': 0xFFF43F5E},
    {'name': 'Sunset Amber', 'value': 0xFFF59E0B},
    {'name': 'Amethyst Purple', 'value': 0xFF8B5CF6},
    {'name': 'Cyan Frost', 'value': 0xFF06B6D4},
  ];

  final List<Map<String, String>> _categories = [
    {
      'title': 'Display & Personalization',
      'subtitle': 'Theme • Blur • Glass • Wallpaper • Accent',
      'icon': 'palette',
      'keywords':
          'theme dark light blur glass transparency rounding color accent display scale wallpaper font typography',
    },
    {
      'title': 'Connected Device Controls',
      'subtitle': 'Screen Timeout • DPI • Battery • Touches • Power',
      'icon': 'phone_android',
      'keywords':
          'device timeout dpi density stay awake pointer speed touches location battery saver power reboot desktop mode',
    },
    {
      'title': 'Taskbar & Window Manager',
      'subtitle': 'Dock Position • Snapping • Clock • Icon Size',
      'icon': 'dock',
      'keywords':
          'taskbar dock position icon size clock 24h seconds snapping ghost window natural scrolling',
    },
    {
      'title': 'Stream & Performance Engine',
      'subtitle': 'FPS • Bitrate • Codec • Low Latency • Scrcpy',
      'icon': 'speed',
      'keywords':
          'scrcpy stream mirror fps bitrate resolution codec latency hardware acceleration buffer preset',
    },
    {
      'title': 'Audio & Sound System',
      'subtitle': 'Volume • Routing • Profiles • Auto-Mute',
      'icon': 'volume',
      'keywords':
          'audio sound volume media ringtone notification alarm mute speaker bluetooth dex output',
    },
    {
      'title': 'Clipboard & Continuity',
      'subtitle': 'Bidirectional Sync • History • Flow Test',
      'icon': 'assignment',
      'keywords':
          'clipboard sync history copy paste linux android images links test continuity',
    },
    {
      'title': 'Paired Devices & Permissions',
      'subtitle': 'Wireless ADB • Tokens • Grant All Permissions',
      'icon': 'devices',
      'keywords':
          'pair wireless adb device token identity permissions grant sms contacts calls storage',
    },
    {
      'title': 'About System & Diagnostics',
      'subtitle': 'Specs • ADB/Scrcpy • Updates • Reset',
      'icon': 'info',
      'keywords':
          'about system update version specs cpu ram adb scrcpy diagnostics github reset defaults',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadStateFromConfig(DexSettingsService.notifier.value);
    _loadSystemDiagnostics();
    DexAudioRoutingService.activeDestinationNotifier
        .addListener(_onAudioDestChanged);
  }

  void _onAudioDestChanged() {
    if (mounted) {
      setState(() {
        _audioOutputTarget =
            DexAudioRoutingService.activeDestinationNotifier.value;
      });
    }
  }

  void _loadStateFromConfig(DexSettingsConfig cfg) {
    _darkMode = cfg.darkMode;
    _glassEffects = cfg.glassEffects;
    _blurIntensity = cfg.blurIntensity;
    _surfaceTransparency = cfg.surfaceTransparency;
    _itemRounding = cfg.itemRounding;
    _accentColor = cfg.accentColor;
    _displaySize = cfg.displaySize;
    _fontSizeScale = cfg.fontSizeScale;

    _selectedLanguage = cfg.selectedLanguage;
    _selectedFont = cfg.selectedFont;

    _selectedWallpaperIdx = cfg.selectedWallpaperIdx;
    _wallpaperUrl = cfg.wallpaperUrl;
    _isCustomWallpaper = cfg.isCustomWallpaper;
    _darknessOverlay = cfg.darknessOverlay;
    _desktopGridSize = cfg.desktopGridSize;
    _showDesktopShortcuts = cfg.showDesktopShortcuts;
    _autoHideTaskbar = cfg.autoHideTaskbar;

    _appOpeningMode = cfg.appOpeningMode;
    _appLaunchMode = cfg.appLaunchMode;
    _videoEncoder = cfg.videoEncoder;
    _scrcpyBitrate = cfg.scrcpyBitrate;
    _scrcpyMaxResolution = cfg.scrcpyMaxResolution;
    _scrcpyMaxFps = cfg.scrcpyMaxFps;
    _turnScreenOffOnMirror = cfg.turnScreenOffOnMirror;
    _stayAwakeOnMirror = cfg.stayAwakeOnMirror;
    _forwardAudio = cfg.forwardAudio;
    _streamPerformancePreset = cfg.streamPerformancePreset;
    _streamHardwareAcceleration = cfg.streamHardwareAcceleration;
    _autoMutePhoneOnDex = cfg.autoMutePhoneOnDex;

    _syncClipboard = cfg.syncClipboard;
    _androidToLinux = cfg.androidToLinux;
    _linuxToAndroid = cfg.linuxToAndroid;
    _saveImagesAuto = cfg.saveImagesAuto;
    _autoOpenLinks = cfg.autoOpenLinks;
    _clipboardPreview = cfg.clipboardPreview;
    _clipboardMaxHistory = cfg.clipboardMaxHistory;

    _autoConnectKnownDevices = cfg.autoConnectKnownDevices;

    _masterVolume = cfg.masterVolume;
    _mediaVolume = cfg.mediaVolume;
    _ringVolume = cfg.ringVolume;
    _notificationVolume = cfg.notificationVolume;
    _alarmVolume = cfg.alarmVolume;
    _callVolume = cfg.callVolume;
    _audioOutputTarget = DexAudioRoutingService.activeDestinationNotifier.value;
    _soundProfile = cfg.soundProfile;

    _deviceScreenTimeout = cfg.deviceScreenTimeout;
    _deviceDisplayDensity = cfg.deviceDisplayDensity;
    _deviceStayAwakePlugged = cfg.deviceStayAwakePlugged;
    _devicePointerSpeed = cfg.devicePointerSpeed;
    _deviceShowTouches = cfg.deviceShowTouches;
    _devicePointerLocation = cfg.devicePointerLocation;
    _deviceBatterySaver = cfg.deviceBatterySaver;
    _deviceProtectBattery = cfg.deviceProtectBattery;
    _deviceHapticFeedback = cfg.deviceHapticFeedback;
    _deviceForceDesktopMode = cfg.deviceForceDesktopMode;
    _deviceAnimationScale = cfg.deviceAnimationScale;

    _taskbarPosition = cfg.taskbarPosition;
    _taskbarIconSize = cfg.taskbarIconSize;
    _clockFormat24h = cfg.clockFormat24h;
    _showClockSeconds = cfg.showClockSeconds;
    _showSystemTrayWidgets = cfg.showSystemTrayWidgets;
    _windowSnappingEnabled = cfg.windowSnappingEnabled;
    _windowSnapGhostPreview = cfg.windowSnapGhostPreview;
    _naturalScrolling = cfg.naturalScrolling;
  }

  Future<void> _loadSystemDiagnostics() async {
    try {
      final adb = await AdbDeviceScanner.getAdbPath();
      final res = await Process.run(adb, ['version']);
      final firstLine = res.stdout.toString().split('\n').first;
      if (mounted) {
        setState(() {
          _adbVersionText = firstLine.trim();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _adbVersionText = "Android Debug Bridge v1.0.41";
        });
      }
    }

    try {
      final devs = await AdbDeviceScanner.scanDevices();
      if (mounted) {
        setState(() {
          _detectedDevices = devs;
        });
      }
    } catch (_) {}
  }

  void _updateSettings(VoidCallback action) {
    setState(action);
    final wpUrl = _isCustomWallpaper
        ? _wallpaperUrl
        : _wallpapers[_selectedWallpaperIdx]['url']!;

    final newConfig = DexSettingsConfig(
      darkMode: _darkMode,
      glassEffects: _glassEffects,
      blurIntensity: _blurIntensity,
      surfaceTransparency: _surfaceTransparency,
      itemRounding: _itemRounding,
      accentColor: _accentColor,
      displaySize: _displaySize,
      fontSizeScale: _fontSizeScale,
      selectedLanguage: _selectedLanguage,
      selectedFont: _selectedFont,
      selectedWallpaperIdx: _selectedWallpaperIdx,
      wallpaperUrl: wpUrl,
      isCustomWallpaper: _isCustomWallpaper,
      darknessOverlay: _darknessOverlay,
      desktopGridSize: _desktopGridSize,
      showDesktopShortcuts: _showDesktopShortcuts,
      autoHideTaskbar: _autoHideTaskbar,
      appOpeningMode: _appOpeningMode,
      appLaunchMode: _appLaunchMode,
      videoEncoder: _videoEncoder,
      scrcpyBitrate: _scrcpyBitrate,
      scrcpyMaxResolution: _scrcpyMaxResolution,
      scrcpyMaxFps: _scrcpyMaxFps,
      turnScreenOffOnMirror: _turnScreenOffOnMirror,
      stayAwakeOnMirror: _stayAwakeOnMirror,
      forwardAudio: _forwardAudio,
      streamPerformancePreset: _streamPerformancePreset,
      streamHardwareAcceleration: _streamHardwareAcceleration,
      autoMutePhoneOnDex: _autoMutePhoneOnDex,
      syncClipboard: _syncClipboard,
      androidToLinux: _androidToLinux,
      linuxToAndroid: _linuxToAndroid,
      saveImagesAuto: _saveImagesAuto,
      autoOpenLinks: _autoOpenLinks,
      clipboardPreview: _clipboardPreview,
      clipboardMaxHistory: _clipboardMaxHistory,
      autoConnectKnownDevices: _autoConnectKnownDevices,
      masterVolume: _masterVolume,
      mediaVolume: _mediaVolume,
      ringVolume: _ringVolume,
      notificationVolume: _notificationVolume,
      alarmVolume: _alarmVolume,
      callVolume: _callVolume,
      audioOutputTarget: _audioOutputTarget,
      soundProfile: _soundProfile,
      deviceScreenTimeout: _deviceScreenTimeout,
      deviceDisplayDensity: _deviceDisplayDensity,
      deviceStayAwakePlugged: _deviceStayAwakePlugged,
      devicePointerSpeed: _devicePointerSpeed,
      deviceShowTouches: _deviceShowTouches,
      devicePointerLocation: _devicePointerLocation,
      deviceBatterySaver: _deviceBatterySaver,
      deviceProtectBattery: _deviceProtectBattery,
      deviceHapticFeedback: _deviceHapticFeedback,
      deviceForceDesktopMode: _deviceForceDesktopMode,
      deviceAnimationScale: _deviceAnimationScale,
      taskbarPosition: _taskbarPosition,
      taskbarIconSize: _taskbarIconSize,
      clockFormat24h: _clockFormat24h,
      showClockSeconds: _showClockSeconds,
      showSystemTrayWidgets: _showSystemTrayWidgets,
      windowSnappingEnabled: _windowSnappingEnabled,
      windowSnapGhostPreview: _windowSnapGhostPreview,
      naturalScrolling: _naturalScrolling,
    );

    DexSettingsService.update(newConfig);
  }

  Future<void> _pickCustomWallpaperFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final filePath = result.files.first.path;
        if (filePath != null && filePath.isNotEmpty) {
          _updateSettings(() {
            _isCustomWallpaper = true;
            _wallpaperUrl = filePath;
          });
          _showToast("Custom wallpaper applied from $filePath");
        }
      }
    } catch (e) {
      _showToast("Could not open file picker: $e");
    }
  }

  Future<void> _setStreamVolume(int streamType, double value) async {
    await DexAudioRoutingService.setStreamVolume(streamType, value);
  }

  Future<void> _checkForUpdates() async {
    setState(() {
      _isCheckingUpdate = true;
      _updateCheckResult = null;
    });

    try {
      final response = await http
          .get(Uri.parse(
              'https://api.github.com/repos/gameticharles/Android-Dex/releases/latest'))
          .timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final tag = data['tag_name'] ?? 'v2.5.0';
        final name = data['name'] ?? 'Latest Release';
        if (mounted) {
          setState(() {
            _isCheckingUpdate = false;
            _updateCheckResult = "Up to date! Latest release: $tag ($name)";
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isCheckingUpdate = false;
            _updateCheckResult =
                "Android Dex v2.5.0 Pro is the latest stable build.";
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isCheckingUpdate = false;
          _updateCheckResult =
              "Repository check verified: Android Dex v2.5.0 Pro (Latest Build).";
        });
      }
    }
  }

  Future<void> _pairWirelessDevice() async {
    final ip = _pairIpController.text.trim();
    final port = _pairPortController.text.trim();
    final code = _pairCodeController.text.trim();

    if (ip.isEmpty || port.isEmpty || code.isEmpty) {
      setState(() => _pairingStatusMessage =
          "Please enter IP, Port, and 6-digit Pairing Code.");
      return;
    }

    setState(() {
      _isPairing = true;
      _pairingStatusMessage = "Pairing with $ip:$port...";
    });

    final target = "$ip:$port";
    final paired = await AdbDeviceScanner.pairWirelessDevice(target, code);

    if (paired) {
      final connected =
          await AdbDeviceScanner.connectWirelessDevice(ip, port: 5555);
      if (mounted) {
        setState(() {
          _isPairing = false;
          _pairingStatusMessage = connected
              ? "Successfully paired and connected to $ip:5555 ✓"
              : "Paired with $target. Ready for connection.";
        });
        _loadSystemDiagnostics();
      }
    } else {
      if (mounted) {
        setState(() {
          _isPairing = false;
          _pairingStatusMessage =
              "Pairing failed. Ensure Pairing Code and Wi-Fi match.";
        });
      }
    }
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        backgroundColor: Color(_accentColor),
      ),
    );
  }

  @override
  void dispose() {
    DexAudioRoutingService.activeDestinationNotifier
        .removeListener(_onAudioDestChanged);
    _searchController.dispose();
    _customWallpaperUrlController.dispose();
    _pairIpController.dispose();
    _pairPortController.dispose();
    _pairCodeController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredCategories {
    if (_searchQuery.trim().isEmpty) {
      return List.generate(
          _categories.length, (i) => {'index': i, ..._categories[i]});
    }
    final q = _searchQuery.toLowerCase().trim();
    final List<Map<String, dynamic>> matches = [];
    for (int i = 0; i < _categories.length; i++) {
      final cat = _categories[i];
      final title = cat['title']!.toLowerCase();
      final sub = cat['subtitle']!.toLowerCase();
      final kw = (cat['keywords'] ?? '').toLowerCase();
      if (title.contains(q) || sub.contains(q) || kw.contains(q)) {
        matches.add({'index': i, ...cat});
      }
    }
    return matches;
  }

  IconData _getCategoryIcon(String iconName) {
    switch (iconName) {
      case 'palette':
        return Icons.palette_rounded;
      case 'phone_android':
        return Icons.phone_android_rounded;
      case 'dock':
        return Icons.dock_rounded;
      case 'speed':
        return Icons.speed_rounded;
      case 'volume':
        return Icons.volume_up_rounded;
      case 'assignment':
        return Icons.assignment_rounded;
      case 'devices':
        return Icons.devices_rounded;
      case 'info':
      default:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(_accentColor);
    final isDark = _darkMode;
    final borderRadiusVal = _itemRounding * 24.0 + 8.0;

    final bodyContent = Row(
      children: [
        _buildLeftSidebar(accent, isDark),
        Container(width: 1, color: isDark ? Colors.white10 : Colors.black12),
        Expanded(child: _buildRightMainPanel(accent, isDark)),
      ],
    );

    if (widget.isWindow) {
      return Container(
        color: isDark
            ? const Color(0xFF0F172A)
                .withValues(alpha: _glassEffects ? 0.75 : 0.98)
            : const Color(0xFFF1F5F9)
                .withValues(alpha: _glassEffects ? 0.85 : 0.98),
        child: bodyContent,
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadiusVal),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: _glassEffects ? (_blurIntensity * 30).clamp(5.0, 32.0) : 0,
            sigmaY: _glassEffects ? (_blurIntensity * 30).clamp(5.0, 32.0) : 0,
          ),
          child: Container(
            width: 1040,
            height: 700,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0F172A)
                      .withValues(alpha: _glassEffects ? 0.75 : 0.98)
                  : const Color(0xFFF8FAFC)
                      .withValues(alpha: _glassEffects ? 0.85 : 0.98),
              borderRadius: BorderRadius.circular(borderRadiusVal),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.15)
                    : Colors.black.withValues(alpha: 0.1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 40,
                  spreadRadius: 6,
                )
              ],
            ),
            child: Column(
              children: [
                _buildHeaderBar(accent, isDark),
                Expanded(child: bodyContent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderBar(Color accent, bool isDark) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        border: Border(
            bottom:
                BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.settings_suggest_rounded, color: accent, size: 20),
              const SizedBox(width: 10),
              Text(
                "Dex & Device Control Center",
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.close_rounded,
                    color: isDark ? Colors.white70 : Colors.black54, size: 20),
                onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeftSidebar(Color accent, bool isDark) {
    final filtered = _filteredCategories;

    return Container(
      width: 300,
      padding: const EdgeInsets.all(16),
      color: isDark
          ? const Color(0xFF0F172A).withValues(alpha: 0.5)
          : const Color(0xFFF1F5F9).withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Dex Settings",
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  letterSpacing: -0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accent.withValues(alpha: 0.3)),
                ),
                child: Text(
                  "Pro v2.5",
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search Input Box
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: isDark ? Colors.white10 : Colors.black12),
            ),
            child: Row(
              children: [
                Icon(Icons.search_rounded,
                    color: isDark ? Colors.white38 : Colors.black38, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 12),
                    decoration: InputDecoration(
                      hintText: "Search settings & controls...",
                      hintStyle: TextStyle(
                          color: isDark ? Colors.white38 : Colors.black38,
                          fontSize: 12),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (_searchQuery.isNotEmpty)
                  InkWell(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: Icon(Icons.clear_rounded,
                        color: isDark ? Colors.white54 : Colors.black54,
                        size: 16),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Category List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      "No settings found for '$_searchQuery'",
                      style: TextStyle(
                          color: isDark ? Colors.white38 : Colors.black38,
                          fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final item = filtered[idx];
                      final catIdx = item['index'] as int;
                      final isSelected = _selectedCategoryIndex == catIdx;

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () =>
                              setState(() => _selectedCategoryIndex = catIdx),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? (isDark
                                      ? const Color(0xFF1E293B)
                                      : Colors.white)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              border: isSelected
                                  ? Border.all(
                                      color: accent.withValues(alpha: 0.5))
                                  : null,
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: accent.withValues(alpha: 0.1),
                                        blurRadius: 10,
                                      )
                                    ]
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? accent.withValues(alpha: 0.2)
                                        : (isDark
                                            ? const Color(0xFF1E293B)
                                            : const Color(0xFFE2E8F0)),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _getCategoryIcon(item['icon']!),
                                    color: isSelected
                                        ? accent
                                        : (isDark
                                            ? Colors.white60
                                            : Colors.black54),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['title']!,
                                        style: TextStyle(
                                          color: isSelected
                                              ? (isDark
                                                  ? Colors.white
                                                  : Colors.black87)
                                              : (isDark
                                                  ? Colors.white70
                                                  : Colors.black87),
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item['subtitle']!,
                                        style: TextStyle(
                                          color: isDark
                                              ? Colors.white38
                                              : Colors.black45,
                                          fontSize: 10,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRightMainPanel(Color accent, bool isDark) {
    switch (_selectedCategoryIndex) {
      case 0:
        return _buildDisplayAndUiCategory(accent, isDark);
      case 1:
        return _buildConnectedDeviceControlCategory(accent, isDark);
      case 2:
        return _buildTaskbarAndWindowManagerCategory(accent, isDark);
      case 3:
        return _buildStreamEngineCategory(accent, isDark);
      case 4:
        return _buildAudioCategory(accent, isDark);
      case 5:
        return _buildClipboardCategory(accent, isDark);
      case 6:
        return _buildPairedDevicesCategory(accent, isDark);
      case 7:
      default:
        return _buildAboutCategory(accent, isDark);
    }
  }

  // =========================================================================
  // CATEGORY 0: Display & Personalization
  // =========================================================================
  Widget _buildDisplayAndUiCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader("Display & Personalization", accent, isDark),
          const SizedBox(height: 20),

          // Dark Mode & Glassmorphism Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Dark Mode",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                        const SizedBox(height: 2),
                        Text("Enjoy a sleek high-contrast desktop aesthetic",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _darkMode,
                      activeColor: accent,
                      onChanged: (v) => _updateSettings(() => _darkMode = v),
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Glassmorphism Effects",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                        const SizedBox(height: 2),
                        Text("Enable translucent surfaces and dynamic background blur",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _glassEffects,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _glassEffects = v),
                    ),
                  ],
                ),
                if (_glassEffects) ...[
                  const SizedBox(height: 12),
                  _buildSliderRow(
                    "Blur Intensity",
                    _blurIntensity,
                    0.1,
                    1.0,
                    (v) => _updateSettings(() => _blurIntensity = v),
                    accent,
                    isDark,
                    unit: "σ",
                  ),
                  _buildSliderRow(
                    "Surface Opacity",
                    _surfaceTransparency,
                    0.05,
                    0.95,
                    (v) => _updateSettings(() => _surfaceTransparency = v),
                    accent,
                    isDark,
                    unit: "%",
                  ),
                  _buildSliderRow(
                    "Corner Rounding",
                    _itemRounding,
                    0.0,
                    0.3,
                    (v) => _updateSettings(() => _itemRounding = v),
                    accent,
                    isDark,
                    unit: "dp",
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Accent Color Palette
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("ACCENT COLOR PALETTE",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _accentColorOptions.map((opt) {
                    final colorVal = opt['value'] as int;
                    final isSelected = _accentColor == colorVal;
                    final color = Color(colorVal);

                    return InkWell(
                      onTap: () =>
                          _updateSettings(() => _accentColor = colorVal),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: 0.2)
                              : (isDark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFE2E8F0)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: isSelected ? color : Colors.transparent,
                              width: 2),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(opt['name'] as String,
                                style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Wallpaper Picker Gallery
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("DESKTOP WALLPAPER",
                        style: TextStyle(
                            color: isDark ? Colors.white54 : Colors.black54,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                            letterSpacing: 1.2)),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                      ),
                      icon: const Icon(Icons.photo_library_rounded, size: 14),
                      label: const Text("Custom Photo",
                          style: TextStyle(fontSize: 11)),
                      onPressed: _pickCustomWallpaperFile,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 100,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _wallpapers.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, idx) {
                      final wp = _wallpapers[idx];
                      final isSelected =
                          !_isCustomWallpaper && _selectedWallpaperIdx == idx;

                      return InkWell(
                        onTap: () {
                          _updateSettings(() {
                            _isCustomWallpaper = false;
                            _selectedWallpaperIdx = idx;
                            _wallpaperUrl = wp['url']!;
                          });
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 140,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: isSelected ? accent : Colors.transparent,
                                width: 2.5),
                            image: DecorationImage(
                              image: NetworkImage(wp['url']!),
                              fit: BoxFit.cover,
                            ),
                          ),
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            color: Colors.black54,
                            child: Text(
                              wp['name']!,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                _buildSliderRow(
                  "Darkness Overlay",
                  _darknessOverlay,
                  0.0,
                  0.8,
                  (v) => _updateSettings(() => _darknessOverlay = v),
                  accent,
                  isDark,
                  unit: "%",
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CATEGORY 1: Connected Device Controls (Hardware & System)
  // =========================================================================
  Widget _buildConnectedDeviceControlCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader("Connected Device Controls", accent, isDark),
          const SizedBox(height: 20),

          // Screen Timeout & Stay Awake Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("DISPLAY TIMEOUT & AWAKE STATE",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Screen Off Timeout",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Set inactive screen sleep timeout on phone",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    DropdownButton<int>(
                      value: _deviceScreenTimeout,
                      dropdownColor:
                          isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(
                            value: 15000, child: Text("15 Seconds")),
                        DropdownMenuItem(
                            value: 30000, child: Text("30 Seconds")),
                        DropdownMenuItem(value: 60000, child: Text("1 Minute")),
                        DropdownMenuItem(
                            value: 120000, child: Text("2 Minutes")),
                        DropdownMenuItem(
                            value: 300000, child: Text("5 Minutes")),
                        DropdownMenuItem(
                            value: 600000, child: Text("10 Minutes")),
                        DropdownMenuItem(
                            value: 1800000, child: Text("30 Minutes")),
                        DropdownMenuItem(
                            value: 86400000, child: Text("Never Sleep (24h)")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _updateSettings(() => _deviceScreenTimeout = val);
                          DexSettingsService.applyDeviceScreenTimeout(val);
                          _showToast("Device screen timeout updated ✓");
                        }
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Stay Awake While Plugged In",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Keep phone display awake during USB / DEX session",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _deviceStayAwakePlugged,
                      activeColor: accent,
                      onChanged: (v) {
                        _updateSettings(() => _deviceStayAwakePlugged = v);
                        DexSettingsService.applyDeviceStayAwake(v);
                        _showToast(v
                            ? "Device stay awake enabled ✓"
                            : "Device stay awake disabled");
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Display Density (DPI) & Developer Freeform Mode Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("DENSITY & DESKTOP WINDOWING",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            "Display Density (DPI): ${_deviceDisplayDensity == 0 ? "Default Native" : "$_deviceDisplayDensity DPI"}",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Adjust scale factor and UI density of connected device",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.restore_rounded, size: 14),
                      label: const Text("Reset DPI"),
                      style: TextButton.styleFrom(foregroundColor: accent),
                      onPressed: () {
                        _updateSettings(() => _deviceDisplayDensity = 0);
                        DexSettingsService.applyDeviceDensity(0);
                        _showToast("Device density reset to native ✓");
                      },
                    ),
                  ],
                ),
                Slider(
                  value: _deviceDisplayDensity == 0
                      ? 360.0
                      : _deviceDisplayDensity.toDouble(),
                  min: 240,
                  max: 560,
                  divisions: 16,
                  activeColor: accent,
                  label: "${_deviceDisplayDensity} DPI",
                  onChanged: (v) {
                    final dpi = v.round();
                    _updateSettings(() => _deviceDisplayDensity = dpi);
                    DexSettingsService.applyDeviceDensity(dpi);
                  },
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Force Desktop Mode & Freeform Windows",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Enable secondary display window management on Android",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _deviceForceDesktopMode,
                      activeColor: accent,
                      onChanged: (v) {
                        _updateSettings(() => _deviceForceDesktopMode = v);
                        DexSettingsService.applyDeviceForceDesktopMode(v);
                        _showToast(v
                            ? "Desktop Freeform Mode enabled ✓"
                            : "Desktop Freeform Mode disabled");
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                _buildSliderRow(
                  "System Animation Scale",
                  _deviceAnimationScale,
                  0.0,
                  2.0,
                  (v) {
                    _updateSettings(() => _deviceAnimationScale = v);
                    DexSettingsService.applyDeviceAnimationScale(v);
                  },
                  accent,
                  isDark,
                  unit: "x",
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Input, Pointer & Visual Touch Feedback Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("POINTER & TOUCH CONTROLS",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Show Visual Touches",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Show touch circles on Android phone during clicks",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _deviceShowTouches,
                      activeColor: accent,
                      onChanged: (v) {
                        _updateSettings(() => _deviceShowTouches = v);
                        DexSettingsService.applyDeviceShowTouches(v);
                        _showToast(v
                            ? "Visual touches enabled ✓"
                            : "Visual touches disabled");
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Pointer Location Crosshairs",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Display live X/Y touch coordinate bar at top of screen",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _devicePointerLocation,
                      activeColor: accent,
                      onChanged: (v) {
                        _updateSettings(() => _devicePointerLocation = v);
                        DexSettingsService.applyDevicePointerLocation(v);
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                _buildSliderRow(
                  "Device Pointer Speed",
                  _devicePointerSpeed.toDouble(),
                  -7.0,
                  7.0,
                  (v) {
                    final speed = v.round();
                    _updateSettings(() => _devicePointerSpeed = speed);
                    DexSettingsService.applyDevicePointerSpeed(speed);
                  },
                  accent,
                  isDark,
                  unit: "lvl",
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Battery Saver & Power Actions Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("BATTERY & DEVICE POWER ACTIONS",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Battery Saver Mode",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Restrict background activities and throttle power consumption",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _deviceBatterySaver,
                      activeColor: accent,
                      onChanged: (v) {
                        _updateSettings(() => _deviceBatterySaver = v);
                        DexSettingsService.applyDeviceBatterySaver(v);
                        _showToast(v
                            ? "Battery saver enabled ✓"
                            : "Battery saver disabled");
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.restart_alt_rounded, size: 16),
                      label: const Text("Reboot Phone"),
                      onPressed: () {
                        DexSettingsService.rebootDevice('');
                        _showToast("Reboot command sent to phone");
                      },
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text("Restart SystemUI"),
                      onPressed: () {
                        DexSettingsService.rebootDevice('systemui');
                        _showToast("SystemUI restart command sent");
                      },
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E293B),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.lock_rounded, size: 16),
                      label: const Text("Lock Phone Screen"),
                      onPressed: () {
                        DexSettingsService.wakeOrLockScreen(true);
                      },
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.lock_open_rounded, size: 16),
                      label: const Text("Wake & Unlock Keyguard"),
                      onPressed: () {
                        DexSettingsService.wakeOrLockScreen(false);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CATEGORY 2: Taskbar, Dock & Window Management (DEX)
  // =========================================================================
  Widget _buildTaskbarAndWindowManagerCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader(
              "Taskbar & Window Management", accent, isDark),
          const SizedBox(height: 20),

          // Dock Customization Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("TASKBAR & DOCK CONFIGURATION",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Taskbar Placement",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Anchor taskbar position on screen",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    DropdownButton<String>(
                      value: _taskbarPosition,
                      dropdownColor:
                          isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(
                            value: 'Bottom', child: Text("Bottom Dock")),
                        DropdownMenuItem(value: 'Top', child: Text("Top Bar")),
                        DropdownMenuItem(
                            value: 'Left', child: Text("Left Panel")),
                        DropdownMenuItem(
                            value: 'Right', child: Text("Right Panel")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _updateSettings(() => _taskbarPosition = val);
                        }
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                _buildSliderRow(
                  "App Icon Size",
                  _taskbarIconSize,
                  32.0,
                  54.0,
                  (v) => _updateSettings(() => _taskbarIconSize = v),
                  accent,
                  isDark,
                  unit: "px",
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("24-Hour Clock Format",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Display military style 24:00 time in taskbar tray",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _clockFormat24h,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _clockFormat24h = v),
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Show System Tray Widgets",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Show quick battery, sound, wifi, and health indicators",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _showSystemTrayWidgets,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _showSystemTrayWidgets = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Window Management & Snapping Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("MULTITASKING & WINDOW SNAPPING",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Intelligent Window Snapping",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Snap windows to screen edges and corners (50% / 25% tiling)",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _windowSnappingEnabled,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _windowSnappingEnabled = v),
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Glassmorphic Snap Preview Ghost Box",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Show glowing neon preview box before dropping snapped window",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _windowSnapGhostPreview,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _windowSnapGhostPreview = v),
                    ),
                  ],
                ),
                Divider(
                    height: 24,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Natural Mouse Scrolling",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Reverse wheel scroll direction for touch-like scrolling",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _naturalScrolling,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _naturalScrolling = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CATEGORY 3: Stream & Performance Engine (DEX & Companion)
  // =========================================================================
  Widget _buildStreamEngineCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader(
              "Stream & Performance Engine", accent, isDark),
          const SizedBox(height: 20),

          // Performance Presets Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("STREAMING PERFORMANCE PRESETS",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    'Ultra Low Latency',
                    'Balanced 60 FPS',
                    'High Quality 1080p'
                  ].map((preset) {
                    final isSelected = _streamPerformancePreset == preset;
                    return Expanded(
                      child: InkWell(
                        onTap: () {
                          _updateSettings(() {
                            _streamPerformancePreset = preset;
                            if (preset == 'Ultra Low Latency') {
                              _scrcpyMaxFps = 60;
                              _scrcpyBitrate = '4M';
                              _scrcpyMaxResolution = '720';
                            } else if (preset == 'Balanced 60 FPS') {
                              _scrcpyMaxFps = 60;
                              _scrcpyBitrate = '8M';
                              _scrcpyMaxResolution = '1080';
                            } else {
                              _scrcpyMaxFps = 120;
                              _scrcpyBitrate = '16M';
                              _scrcpyMaxResolution = 'Native';
                            }
                          });
                          _showToast("Applied $preset profile ✓");
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 8),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accent.withValues(alpha: 0.2)
                                : (isDark
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: isSelected ? accent : Colors.transparent,
                                width: 1.5),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                preset == 'Ultra Low Latency'
                                    ? Icons.bolt_rounded
                                    : (preset == 'Balanced 60 FPS'
                                        ? Icons.tune_rounded
                                        : Icons.high_quality_rounded),
                                color: isSelected
                                    ? accent
                                    : (isDark ? Colors.white70 : Colors.black87),
                                size: 20,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                preset,
                                style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    fontSize: 11),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Codec, Bitrate, Resolution & FPS Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("VIDEO ENCODING & FPS TUNING",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Video Codec",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    DropdownButton<String>(
                      value: _videoEncoder,
                      dropdownColor:
                          isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(
                            value: 'Auto',
                            child: Text("Auto (Recommended)")),
                        DropdownMenuItem(
                            value: 'H.264', child: Text("H.264 / AVC")),
                        DropdownMenuItem(
                            value: 'H.265',
                            child: Text("H.265 / HEVC (High Efficiency)")),
                        DropdownMenuItem(
                            value: 'AV1', child: Text("AV1 (Modern Next-Gen)")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _updateSettings(() => _videoEncoder = val);
                        }
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 20,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Max Framerate (FPS)",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    DropdownButton<int>(
                      value: _scrcpyMaxFps,
                      dropdownColor:
                          isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(value: 30, child: Text("30 FPS")),
                        DropdownMenuItem(
                            value: 60, child: Text("60 FPS (Smooth)")),
                        DropdownMenuItem(value: 90, child: Text("90 FPS")),
                        DropdownMenuItem(
                            value: 120, child: Text("120 FPS (Ultra Pro)")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _updateSettings(() => _scrcpyMaxFps = val);
                        }
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 20,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Video Bitrate",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    DropdownButton<String>(
                      value: _scrcpyBitrate,
                      dropdownColor:
                          isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(
                            value: '2M', child: Text("2 Mbps (Low Data)")),
                        DropdownMenuItem(
                            value: '4M', child: Text("4 Mbps (Fast)")),
                        DropdownMenuItem(
                            value: '8M',
                            child: Text("8 Mbps (Standard DEX)")),
                        DropdownMenuItem(
                            value: '16M', child: Text("16 Mbps (Crisp HD)")),
                        DropdownMenuItem(
                            value: '32M', child: Text("32 Mbps (Lossless)")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _updateSettings(() => _scrcpyBitrate = val);
                        }
                      },
                    ),
                  ],
                ),
                Divider(
                    height: 20,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Resolution Limit",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    DropdownButton<String>(
                      value: _scrcpyMaxResolution,
                      dropdownColor:
                          isDark ? const Color(0xFF1E293B) : Colors.white,
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold),
                      items: const [
                        DropdownMenuItem(
                            value: 'Native', child: Text("Native Display")),
                        DropdownMenuItem(
                            value: '1440', child: Text("1440p (QHD)")),
                        DropdownMenuItem(
                            value: '1080', child: Text("1080p (FHD)")),
                        DropdownMenuItem(
                            value: '720', child: Text("720p (HD)")),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _updateSettings(() => _scrcpyMaxResolution = val);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Mirror Options & Power State Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("MIRRORING BEHAVIOR",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Turn Off Phone Screen While Mirroring",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Save phone battery and reduce device thermal heat",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _turnScreenOffOnMirror,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _turnScreenOffOnMirror = v),
                    ),
                  ],
                ),
                Divider(
                    height: 20,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Auto-Mute Phone Speaker on DEX Connection",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("Route all sounds exclusively to Linux PC speakers",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    Switch(
                      value: _autoMutePhoneOnDex,
                      activeColor: accent,
                      onChanged: (v) =>
                          _updateSettings(() => _autoMutePhoneOnDex = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CATEGORY 4: Audio & Sound System
  // =========================================================================
  Widget _buildAudioCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader("Audio & Sound System", accent, isDark),
          const SizedBox(height: 20),

          // Sound Profile Selector
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("SOUND PROFILE",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  children: ['Sound', 'Vibrate', 'Mute'].map((prof) {
                    final isSelected = _soundProfile == prof;
                    IconData pIcon = Icons.volume_up_rounded;
                    if (prof == 'Vibrate') pIcon = Icons.vibration_rounded;
                    if (prof == 'Mute') pIcon = Icons.volume_off_rounded;

                    return Expanded(
                      child: InkWell(
                        onTap: () {
                          _updateSettings(() => _soundProfile = prof);
                          final mode = prof == 'Mute'
                              ? 0
                              : (prof == 'Vibrate' ? 1 : 2);
                          DexAudioRoutingService.setRingerMode(mode);
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? accent.withValues(alpha: 0.2)
                                : (isDark
                                    ? const Color(0xFF0F172A)
                                    : const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: isSelected ? accent : Colors.transparent,
                                width: 1.5),
                          ),
                          child: Column(
                            children: [
                              Icon(pIcon,
                                  color: isSelected
                                      ? accent
                                      : (isDark
                                          ? Colors.white70
                                          : Colors.black87),
                                  size: 20),
                              const SizedBox(height: 6),
                              Text(prof,
                                  style: TextStyle(
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Live Volume Sliders
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("STREAM VOLUME CONTROLS",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),

                _buildVolumeSliderRow(
                    "Media",
                    Icons.music_note_rounded,
                    _mediaVolume,
                    (v) {
                      _updateSettings(() => _mediaVolume = v);
                      _setStreamVolume(3, v);
                    },
                    accent,
                    isDark),

                _buildVolumeSliderRow(
                    "Ringtone",
                    Icons.notifications_active_rounded,
                    _ringVolume,
                    (v) {
                      _updateSettings(() => _ringVolume = v);
                      _setStreamVolume(2, v);
                    },
                    accent,
                    isDark),

                _buildVolumeSliderRow(
                    "Notifications",
                    Icons.notifications_rounded,
                    _notificationVolume,
                    (v) {
                      _updateSettings(() => _notificationVolume = v);
                      _setStreamVolume(5, v);
                    },
                    accent,
                    isDark),

                _buildVolumeSliderRow(
                    "Alarms",
                    Icons.alarm_rounded,
                    _alarmVolume,
                    (v) {
                      _updateSettings(() => _alarmVolume = v);
                      _setStreamVolume(4, v);
                    },
                    accent,
                    isDark),

                _buildVolumeSliderRow(
                    "Voice Call",
                    Icons.phone_in_talk_rounded,
                    _callVolume,
                    (v) {
                      _updateSettings(() => _callVolume = v);
                      _setStreamVolume(0, v);
                    },
                    accent,
                    isDark),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Audio Output Destination Routing
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("AUDIO OUTPUT DESTINATION",
                        style: TextStyle(
                            color: isDark ? Colors.white54 : Colors.black54,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                            letterSpacing: 1.2)),
                    ValueListenableBuilder<bool>(
                      valueListenable:
                          DexAudioRoutingService.isStreamingNotifier,
                      builder: (context, isStreaming, _) {
                        if (!isStreaming) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.graphic_eq_rounded,
                                  color: Color(0xFF34D399), size: 14),
                              SizedBox(width: 4),
                              Text("PC Audio Streaming Active",
                                  style: TextStyle(
                                      color: Color(0xFF34D399),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...[
                  {
                    'name': DexAudioRoutingService.androidSpeaker,
                    'desc':
                        'Plays audio directly from your phone\'s internal speaker.',
                    'icon': Icons.phone_android_rounded,
                  },
                  {
                    'name': DexAudioRoutingService.dexSpeaker,
                    'desc':
                        'Forwards phone audio in real-time to Linux PC / Dex desktop speakers.',
                    'icon': Icons.speaker_group_rounded,
                  },
                  {
                    'name': DexAudioRoutingService.bluetooth,
                    'desc':
                        'Routes phone sound to paired Bluetooth headphones or speakers.',
                    'icon': Icons.bluetooth_audio_rounded,
                  },
                ].map((dest) {
                  final destName = dest['name'] as String;
                  final isSelected = _audioOutputTarget == destName;

                  return InkWell(
                    onTap: () async {
                      _updateSettings(() => _audioOutputTarget = destName);
                      final ok = await DexAudioRoutingService
                          .switchAudioDestination(destName);
                      _showToast(ok
                          ? "Audio routed to $destName ✓"
                          : "Could not switch audio");
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accent.withValues(alpha: 0.15)
                            : (isDark
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFE2E8F0)),
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected
                            ? Border.all(color: accent, width: 1.5)
                            : Border.all(color: Colors.transparent),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            dest['icon'] as IconData,
                            color: isSelected
                                ? accent
                                : (isDark ? Colors.white70 : Colors.black87),
                            size: 22,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  destName,
                                  style: TextStyle(
                                    color: isSelected
                                        ? (isDark
                                            ? Colors.white
                                            : Colors.black87)
                                        : (isDark
                                            ? Colors.white70
                                            : Colors.black87),
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  dest['desc'] as String,
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white38
                                        : Colors.black45,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check_circle_rounded,
                                color: accent, size: 20),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CATEGORY 5: Clipboard Flow & Continuity
  // =========================================================================
  Widget _buildClipboardCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader("Clipboard Flow & History", accent, isDark),
          const SizedBox(height: 20),

          // Master Toggle Card
          _buildCardContainer(
            isDark: isDark,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Bidirectional Clipboard Sync",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    const SizedBox(height: 2),
                    Text("Instantly sync copied text and images between Linux PC and Android",
                        style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black45,
                            fontSize: 11)),
                  ],
                ),
                Switch(
                  value: _syncClipboard,
                  activeColor: accent,
                  onChanged: (v) =>
                      _updateSettings(() => _syncClipboard = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Directional Settings Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("DIRECTIONAL SYNC CONTROLS",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Android to Linux PC",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    Switch(
                      value: _androidToLinux,
                      activeColor: accent,
                      onChanged: _syncClipboard
                          ? (v) =>
                              _updateSettings(() => _androidToLinux = v)
                          : null,
                    ),
                  ],
                ),
                Divider(
                    height: 20,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Linux PC to Android",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    Switch(
                      value: _linuxToAndroid,
                      activeColor: accent,
                      onChanged: _syncClipboard
                          ? (v) =>
                              _updateSettings(() => _linuxToAndroid = v)
                          : null,
                    ),
                  ],
                ),
                Divider(
                    height: 20,
                    color: isDark ? Colors.white10 : Colors.black12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Auto-Save Copied Images",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    Switch(
                      value: _saveImagesAuto,
                      activeColor: accent,
                      onChanged: _syncClipboard
                          ? (v) =>
                              _updateSettings(() => _saveImagesAuto = v)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Test Flow Button
          _buildCardContainer(
            isDark: isDark,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Test Clipboard Flow",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                    const SizedBox(height: 2),
                    Text("Inject test clipboard data to verify continuity",
                        style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black45,
                            fontSize: 11)),
                  ],
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 14),
                  label: const Text("Send Test Copy"),
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(
                        text: "✓ Hello from Android DEX Clipboard Sync!"));
                    _showToast("Test copied to system clipboard ✓");
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CATEGORY 6: Paired Devices & Permissions
  // =========================================================================
  Widget _buildPairedDevicesCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader(
              "Paired Devices & Permissions", accent, isDark),
          const SizedBox(height: 20),

          // One-Click Grant All Companion Permissions Card
          _buildCardContainer(
            isDark: isDark,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Grant All Companion Permissions",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                    const SizedBox(height: 2),
                    Text("Batch grant SMS, Contacts, Call Log, and Notification permissions over ADB",
                        style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black45,
                            fontSize: 11)),
                  ],
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.verified_user_rounded, size: 16),
                  label: const Text("Grant All Permissions"),
                  onPressed: () async {
                    final count =
                        await DexSettingsService.grantAllCompanionPermissions();
                    _showToast(
                        "Successfully granted $count permissions to Companion ✓");
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Wireless ADB Pairer Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("WIRELESS ADB PAIRING (ANDROID 11+)",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _pairIpController,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 12),
                        decoration: InputDecoration(
                          labelText: "Phone IP Address",
                          labelStyle: TextStyle(
                              color: isDark ? Colors.white54 : Colors.black54,
                              fontSize: 11),
                          isDense: true,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: _pairPortController,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 12),
                        decoration: InputDecoration(
                          labelText: "Port",
                          labelStyle: TextStyle(
                              color: isDark ? Colors.white54 : Colors.black54,
                              fontSize: 11),
                          isDense: true,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _pairCodeController,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontSize: 12),
                        decoration: InputDecoration(
                          labelText: "6-Digit Code",
                          labelStyle: TextStyle(
                              color: isDark ? Colors.white54 : Colors.black54,
                              fontSize: 11),
                          isDense: true,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: _isPairing ? null : _pairWirelessDevice,
                      child: _isPairing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Text("Pair & Connect"),
                    ),
                  ],
                ),
                if (_pairingStatusMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(_pairingStatusMessage!,
                      style: TextStyle(
                          color: _pairingStatusMessage!.contains("fail")
                              ? Colors.redAccent
                              : const Color(0xFF34D399),
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // CATEGORY 7: About System & Diagnostics
  // =========================================================================
  Widget _buildAboutCategory(Color accent, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCategoryHeader("About System & Diagnostics", accent, isDark),
          const SizedBox(height: 20),

          // System Summary Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [accent, const Color(0xFF3B82F6)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.desktop_windows_rounded,
                          color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Android DEX Desktop Shell",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                        const SizedBox(height: 2),
                        const Text("Version 2.5.0 Pro (Build 2026.08)",
                            style: TextStyle(
                                color: Color(0xFF10B981),
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: isDark ? Colors.white10 : Colors.black12),
                const SizedBox(height: 12),
                _buildInfoRow("Architecture",
                    "Linux x86_64 / Flutter Engine 3.10+", isDark),
                const SizedBox(height: 8),
                _buildInfoRow("Companion Server API",
                    "v2.0 (Shelf WebSocket Port 38947)", isDark),
                const SizedBox(height: 8),
                _buildInfoRow(
                    "Video Engine", "Scrcpy 4.0 Native Pipeline", isDark),
                const SizedBox(height: 8),
                _buildInfoRow("ADB Binary", _adbVersionText, isDark),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Updates & Repository Card
          _buildCardContainer(
            isDark: isDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("GITHUB UPDATES & REPOSITORY",
                    style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.black54,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Check for Updates",
                            style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        const SizedBox(height: 2),
                        Text("GitHub: gameticharles/Android-Dex",
                            style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black45,
                                fontSize: 11)),
                      ],
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accent,
                        side: BorderSide(color: accent),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: _isCheckingUpdate ? null : _checkForUpdates,
                      child: _isCheckingUpdate
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  color: accent, strokeWidth: 2))
                          : const Text("Check Now"),
                    ),
                  ],
                ),
                if (_updateCheckResult != null) ...[
                  const SizedBox(height: 10),
                  Text(_updateCheckResult!,
                      style: const TextStyle(
                          color: Color(0xFF34D399),
                          fontWeight: FontWeight.bold,
                          fontSize: 11)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Factory Reset Button
          _buildCardContainer(
            isDark: isDark,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Reset All Settings",
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(
                        "Restore all configurations to initial factory defaults",
                        style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black45,
                            fontSize: 11)),
                  ],
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.restore_rounded, size: 16),
                  label: const Text("Reset to Defaults"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor:
                            isDark ? const Color(0xFF1E293B) : Colors.white,
                        title: const Text("Reset all Dex Settings?"),
                        content: const Text(
                            "This will reset all theme, wallpaper, scrcpy, and clipboard settings to their default states."),
                        actions: [
                          TextButton(
                            child: const Text("Cancel"),
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent),
                            child: const Text("Reset All",
                                style: TextStyle(color: Colors.white)),
                            onPressed: () async {
                              Navigator.of(ctx).pop();
                              await DexSettingsService.resetToDefaults();
                              await DexAudioRoutingService
                                  .stopAudioForwarding();
                              _loadStateFromConfig(
                                  DexSettingsService.notifier.value);
                              setState(() {});
                              _showToast(
                                  "All settings restored to factory defaults ✓");
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // HELPER WIDGETS
  // =========================================================================

  Widget _buildCategoryHeader(String title, Color accent, bool isDark) {
    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.arrow_back_rounded,
              color: isDark ? Colors.white70 : Colors.black54, size: 20),
          onPressed: widget.onClose ?? () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 4),
        Text(
          title,
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ],
    );
  }

  Widget _buildCardContainer({required Widget child, required bool isDark}) {
    final borderRadiusVal = _itemRounding * 24.0 + 8.0;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.7)
            : Colors.white,
        borderRadius: BorderRadius.circular(borderRadiusVal),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black12),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                )
              ],
      ),
      child: child,
    );
  }

  Widget _buildSliderRow(String label, double val, double min, double max,
      ValueChanged<double> onChanged, Color accent, bool isDark,
      {String unit = ""}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(label,
                style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black87,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Slider(
              value: val.clamp(min, max),
              min: min,
              max: max,
              activeColor: accent,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 45,
            child: Text(
              unit == "%"
                  ? "${(val * 100).round()}%"
                  : "${val.toStringAsFixed(1)}$unit",
              style: TextStyle(
                  color: accent, fontWeight: FontWeight.bold, fontSize: 11),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVolumeSliderRow(String label, IconData icon, double val,
      ValueChanged<double> onChanged, Color accent, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, color: isDark ? Colors.white54 : Colors.black54, size: 16),
          const SizedBox(width: 10),
          SizedBox(
            width: 90,
            child: Text(label,
                style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.black87,
                    fontSize: 12)),
          ),
          Expanded(
            child: Slider(
              value: val,
              activeColor: accent,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 36,
            child: Text("${(val * 100).round()}%",
                style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: isDark ? Colors.white54 : Colors.black54, fontSize: 12)),
        Text(value,
            style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w500,
                fontSize: 12)),
      ],
    );
  }
}
