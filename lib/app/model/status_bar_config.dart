import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Status bar icons the user can customise / toggle (editor "Customize Icon" section).
enum StatusIcon { airplane, ringer, dateTime, hotspot, emotion, wifi, signal, data, animation, charge }

extension StatusIconX on StatusIcon {
  String get label => switch (this) {
    StatusIcon.airplane => 'Airplane'.tr,
    StatusIcon.ringer => 'Ringer'.tr,
    StatusIcon.dateTime => 'Date & Time'.tr,
    StatusIcon.hotspot => 'Hotspot'.tr,
    StatusIcon.emotion => 'Emotion'.tr,
    StatusIcon.wifi => 'Wifi'.tr,
    StatusIcon.signal => 'Signal'.tr,
    StatusIcon.data => 'Data'.tr,
    StatusIcon.animation => 'Animation'.tr,
    StatusIcon.charge => 'Charge'.tr,
  };

  IconData get icon => switch (this) {
    StatusIcon.airplane => Icons.airplanemode_active_rounded,
    StatusIcon.ringer => Icons.notifications_active_rounded,
    StatusIcon.dateTime => Icons.schedule_rounded,
    StatusIcon.hotspot => Icons.wifi_tethering_rounded,
    StatusIcon.emotion => Icons.sentiment_satisfied_alt_rounded,
    StatusIcon.wifi => Icons.wifi_rounded,
    StatusIcon.signal => Icons.signal_cellular_alt_rounded,
    StatusIcon.data => Icons.five_g_rounded,
    StatusIcon.animation => Icons.directions_run_rounded,
    StatusIcon.charge => Icons.bolt_rounded,
  };
}

/// Date text next to the clock (Date & Time icon screen). [sample] is shown in the picker.
enum DateFormatStyle { full, dayDate, monthDate, weekday }

extension DateFormatStyleX on DateFormatStyle {
  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _wdLong = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// e.g. "Wed, Nov 18" / "Wed, 18" / "Nov 18" / "Wednesday". Same patterns as the native overlay.
  String format(DateTime d) => switch (this) {
    DateFormatStyle.full => '${_wd[d.weekday - 1].tr}, ${_mo[d.month - 1].tr} ${d.day}',
    DateFormatStyle.dayDate => '${_wd[d.weekday - 1].tr}, ${d.day}',
    DateFormatStyle.monthDate => '${_mo[d.month - 1].tr} ${d.day}',
    DateFormatStyle.weekday => _wdLong[d.weekday - 1].tr,
  };
}

/// Weight of the date / time text (Date & Time "Date Style" cards).
enum DateTextStyle { regular, bold, light }

extension DateTextStyleX on DateTextStyle {
  FontWeight get weight => switch (this) {
    DateTextStyle.regular => FontWeight.w700,
    DateTextStyle.bold => FontWeight.w900,
    DateTextStyle.light => FontWeight.w300,
  };
}

/// Network label options (Data icon screen).
const dataTypes = ['Auto', '2G', '3G', '4G', '5G', '6G', '7G', '8G', '9G'];

/// One sticker floating on the screen (Sticker screen). Same coordinates in the app preview and the
/// native overlay: [x] = centre as a fraction of screen width, [y] = centre in dp from the screen top.
@immutable
class StickerPlacement {
  const StickerPlacement({required this.id, this.x = 0.6, this.y = 110, this.sizeDp = 80, this.rotation = 0});

  /// Catalog item id (sticker art).
  final String id;
  final double x;
  final double y;
  final double sizeDp;

  /// Degrees.
  final double rotation;

  static const maxStickers = 5;
  static const minSize = 40.0;
  static const maxSize = 160.0;
  static const maxY = 760.0;

  StickerPlacement copyWith({double? x, double? y, double? sizeDp, double? rotation}) => StickerPlacement(
    id: id,
    x: (x ?? this.x).clamp(0.04, 0.96).toDouble(),
    y: (y ?? this.y).clamp(0, maxY).toDouble(),
    sizeDp: (sizeDp ?? this.sizeDp).clamp(minSize, maxSize).toDouble(),
    rotation: (rotation ?? this.rotation).clamp(-180, 180).toDouble(),
  );

  Map<String, dynamic> toJson() => {'id': id, 'x': x, 'y': y, 'sizeDp': sizeDp, 'rotation': rotation};

  static StickerPlacement? fromJson(Object? j) {
    if (j is! Map || j['id'] is! String) return null;
    double n(Object? v, double d) => v is num ? v.toDouble() : d;
    return StickerPlacement(
      id: j['id'] as String,
      x: n(j['x'], 0.6),
      y: n(j['y'], 110),
      sizeDp: n(j['sizeDp'], 80),
      rotation: n(j['rotation'], 0),
    );
  }
}

/// Everything the custom status bar needs. Shared by the editor preview,
/// troll / animation / notch screens and (phase 2) sent as JSON to the native overlay.
@immutable
class StatusBarConfig {
  const StatusBarConfig({
    this.batteryId = 'battery_trending_01',
    this.emojiId,
    this.backgroundId,
    this.backgroundColor,
    this.heightDp = 36,
    this.leftMarginDp = 16,
    this.rightMarginDp = 16,
    this.batterySizeDp = 40,
    this.emojiSizeDp = 28,
    this.showPercent = true,
    this.percentColor = const Color(0xFF1A1A2E),
    this.iconColor = const Color(0xFF1A1A2E),
    this.hiddenIcons = const {},
    this.iconSizes = const {},
    this.iconColors = const {},
    this.showDate = false,
    this.dateFormat = DateFormatStyle.full,
    this.dateStyle = DateTextStyle.regular,
    this.dataType = 'Auto',
    this.trollEnabled = false,
    this.trollPercent = 100,
    this.trollTemplateId,
    this.animationEnabled = false,
    this.animationId,
    this.animationSizeDp = 40,
    this.notchEnabled = false,
    this.notchId,
    this.stickersEnabled = false,
    this.stickers = const [],
    this.petsEnabled = false,
    this.pets = const [],
    this.petSizeDp = 72,
    this.islandEnabled = false,
    this.islandPendantId,
    this.islandShowPendant = true,
    this.islandLeftId,
    this.islandRightId,
    this.islandResident = true,
    this.islandCharging = true,
    this.islandOffsetX = 0,
    this.islandOffsetY = 0,
    this.islandScale = 1,
  });

  final String batteryId;
  final String? emojiId;
  final String? backgroundId;
  final Color? backgroundColor;
  final double heightDp;
  final double leftMarginDp;
  final double rightMarginDp;
  final double batterySizeDp;
  final double emojiSizeDp;
  final bool showPercent;
  final Color percentColor;
  final Color iconColor;
  final Set<StatusIcon> hiddenIcons;

  // Per-icon screens (editor → Customize Icon → tap an icon)
  /// Size override per icon (dp). Missing → [defaultIconSizeDp].
  final Map<StatusIcon, double> iconSizes;

  /// Colour override per icon. Missing → [iconColor].
  final Map<StatusIcon, Color> iconColors;
  final bool showDate;
  final DateFormatStyle dateFormat;
  final DateTextStyle dateStyle;
  final String dataType;

  static const defaultIconSizeDp = 16.0;
  static const minIconSizeDp = 10.0;
  static const maxIconSizeDp = 28.0;

  double iconSizeOf(StatusIcon i) => iconSizes[i] ?? defaultIconSizeDp;
  Color iconColorOf(StatusIcon i) => iconColors[i] ?? iconColor;

  // Battery troll
  final bool trollEnabled;
  final int trollPercent;
  final String? trollTemplateId;

  // Animation
  final bool animationEnabled;
  final String? animationId;
  final double animationSizeDp;

  // Notch
  final bool notchEnabled;
  final String? notchId;

  // Stickers (max [StickerPlacement.maxStickers])
  final bool stickersEnabled;
  final List<StickerPlacement> stickers;

  // Pet On Screen: pets walking along the bottom of the screen (max [maxPets]).
  final bool petsEnabled;
  final List<String> pets;
  final double petSizeDp;

  static const maxPets = 6;

  // Dynamic Island: black pill at the top centre (over the camera) + pendant hanging under it.
  final bool islandEnabled;
  final String? islandPendantId;
  final bool islandShowPendant;

  /// Mini art inside the pill, left / right (catalog id; null = none).
  final String? islandLeftId;
  final String? islandRightId;

  /// Always-visible pill ("Animated Island"). Off → the pill only appears for events (charging).
  final bool islandResident;

  /// Expand to "⚡ Charging xx%" for a few seconds when the charger is plugged in.
  final bool islandCharging;

  /// Position tab: offset from the default spot (dp) and size factor.
  final double islandOffsetX;
  final double islandOffsetY;
  final double islandScale;

  bool isIconVisible(StatusIcon i) => !hiddenIcons.contains(i);

  StatusBarConfig copyWith({
    String? batteryId,
    String? emojiId,
    bool clearEmoji = false,
    String? backgroundId,
    bool clearBackground = false,
    Color? backgroundColor,
    bool clearBackgroundColor = false,
    double? heightDp,
    double? leftMarginDp,
    double? rightMarginDp,
    double? batterySizeDp,
    double? emojiSizeDp,
    bool? showPercent,
    Color? percentColor,
    Color? iconColor,
    Set<StatusIcon>? hiddenIcons,
    Map<StatusIcon, double>? iconSizes,
    Map<StatusIcon, Color>? iconColors,
    bool? showDate,
    DateFormatStyle? dateFormat,
    DateTextStyle? dateStyle,
    String? dataType,
    bool? trollEnabled,
    int? trollPercent,
    String? trollTemplateId,
    bool clearTrollTemplate = false,
    bool? animationEnabled,
    String? animationId,
    bool clearAnimation = false,
    double? animationSizeDp,
    bool? notchEnabled,
    String? notchId,
    bool clearNotch = false,
    bool? stickersEnabled,
    List<StickerPlacement>? stickers,
    bool? petsEnabled,
    List<String>? pets,
    double? petSizeDp,
    bool? islandEnabled,
    String? islandPendantId,
    bool? islandShowPendant,
    String? islandLeftId,
    bool clearIslandLeft = false,
    String? islandRightId,
    bool clearIslandRight = false,
    bool? islandResident,
    bool? islandCharging,
    double? islandOffsetX,
    double? islandOffsetY,
    double? islandScale,
  }) {
    return StatusBarConfig(
      batteryId: batteryId ?? this.batteryId,
      emojiId: clearEmoji ? null : (emojiId ?? this.emojiId),
      backgroundId: clearBackground ? null : (backgroundId ?? this.backgroundId),
      backgroundColor: clearBackgroundColor ? null : (backgroundColor ?? this.backgroundColor),
      heightDp: heightDp ?? this.heightDp,
      leftMarginDp: leftMarginDp ?? this.leftMarginDp,
      rightMarginDp: rightMarginDp ?? this.rightMarginDp,
      batterySizeDp: batterySizeDp ?? this.batterySizeDp,
      emojiSizeDp: emojiSizeDp ?? this.emojiSizeDp,
      showPercent: showPercent ?? this.showPercent,
      percentColor: percentColor ?? this.percentColor,
      iconColor: iconColor ?? this.iconColor,
      hiddenIcons: hiddenIcons ?? this.hiddenIcons,
      iconSizes: iconSizes ?? this.iconSizes,
      iconColors: iconColors ?? this.iconColors,
      showDate: showDate ?? this.showDate,
      dateFormat: dateFormat ?? this.dateFormat,
      dateStyle: dateStyle ?? this.dateStyle,
      dataType: dataType ?? this.dataType,
      trollEnabled: trollEnabled ?? this.trollEnabled,
      trollPercent: trollPercent ?? this.trollPercent,
      trollTemplateId: clearTrollTemplate ? null : (trollTemplateId ?? this.trollTemplateId),
      animationEnabled: animationEnabled ?? this.animationEnabled,
      animationId: clearAnimation ? null : (animationId ?? this.animationId),
      animationSizeDp: animationSizeDp ?? this.animationSizeDp,
      notchEnabled: notchEnabled ?? this.notchEnabled,
      notchId: clearNotch ? null : (notchId ?? this.notchId),
      stickersEnabled: stickersEnabled ?? this.stickersEnabled,
      stickers: stickers ?? this.stickers,
      petsEnabled: petsEnabled ?? this.petsEnabled,
      pets: pets ?? this.pets,
      petSizeDp: petSizeDp ?? this.petSizeDp,
      islandEnabled: islandEnabled ?? this.islandEnabled,
      islandPendantId: islandPendantId ?? this.islandPendantId,
      islandShowPendant: islandShowPendant ?? this.islandShowPendant,
      islandLeftId: clearIslandLeft ? null : (islandLeftId ?? this.islandLeftId),
      islandRightId: clearIslandRight ? null : (islandRightId ?? this.islandRightId),
      islandResident: islandResident ?? this.islandResident,
      islandCharging: islandCharging ?? this.islandCharging,
      islandOffsetX: islandOffsetX ?? this.islandOffsetX,
      islandOffsetY: islandOffsetY ?? this.islandOffsetY,
      islandScale: islandScale ?? this.islandScale,
    );
  }

  // Value equality via the serialized form (keeps == in sync with toJson automatically).
  @override
  bool operator ==(Object other) => other is StatusBarConfig && jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;

  Map<String, dynamic> toJson() => {
    'batteryId': batteryId,
    'emojiId': emojiId,
    'backgroundId': backgroundId,
    'backgroundColor': backgroundColor?.toARGB32(),
    'heightDp': heightDp,
    'leftMarginDp': leftMarginDp,
    'rightMarginDp': rightMarginDp,
    'batterySizeDp': batterySizeDp,
    'emojiSizeDp': emojiSizeDp,
    'showPercent': showPercent,
    'percentColor': percentColor.toARGB32(),
    'iconColor': iconColor.toARGB32(),
    'hiddenIcons': hiddenIcons.map((e) => e.name).toList()..sort(), // sorted → stable ==
    // Keyed by StatusIcon.name, keys sorted → stable ==.
    'iconSizes': {
      for (final i in StatusIcon.values)
        if (iconSizes[i] != null) i.name: iconSizes[i],
    },
    'iconColors': {
      for (final i in StatusIcon.values)
        if (iconColors[i] != null) i.name: iconColors[i]!.toARGB32(),
    },
    'showDate': showDate,
    'dateFormat': dateFormat.name,
    'dateStyle': dateStyle.name,
    'dataType': dataType,
    'trollEnabled': trollEnabled,
    'trollPercent': trollPercent,
    'trollTemplateId': trollTemplateId,
    'animationEnabled': animationEnabled,
    'animationId': animationId,
    'animationSizeDp': animationSizeDp,
    'notchEnabled': notchEnabled,
    'notchId': notchId,
    'stickersEnabled': stickersEnabled,
    'stickers': [for (final st in stickers) st.toJson()],
    'petsEnabled': petsEnabled,
    'pets': pets,
    'petSizeDp': petSizeDp,
    'islandEnabled': islandEnabled,
    'islandPendantId': islandPendantId,
    'islandShowPendant': islandShowPendant,
    'islandLeftId': islandLeftId,
    'islandRightId': islandRightId,
    'islandResident': islandResident,
    'islandCharging': islandCharging,
    'islandOffsetX': islandOffsetX,
    'islandOffsetY': islandOffsetY,
    'islandScale': islandScale,
  };

  factory StatusBarConfig.fromJson(Map<String, dynamic> j) {
    Color? c(Object? v) => v is int ? Color(v) : null;
    const d = StatusBarConfig();
    return StatusBarConfig(
      batteryId: j['batteryId'] as String? ?? d.batteryId,
      emojiId: j['emojiId'] as String?,
      backgroundId: j['backgroundId'] as String?,
      backgroundColor: c(j['backgroundColor']),
      heightDp: (j['heightDp'] as num?)?.toDouble() ?? d.heightDp,
      leftMarginDp: (j['leftMarginDp'] as num?)?.toDouble() ?? d.leftMarginDp,
      rightMarginDp: (j['rightMarginDp'] as num?)?.toDouble() ?? d.rightMarginDp,
      batterySizeDp: (j['batterySizeDp'] as num?)?.toDouble() ?? d.batterySizeDp,
      emojiSizeDp: (j['emojiSizeDp'] as num?)?.toDouble() ?? d.emojiSizeDp,
      showPercent: j['showPercent'] as bool? ?? d.showPercent,
      percentColor: c(j['percentColor']) ?? d.percentColor,
      iconColor: c(j['iconColor']) ?? d.iconColor,
      hiddenIcons: ((j['hiddenIcons'] as List?) ?? const [])
          .map((n) => StatusIcon.values.where((e) => e.name == n).firstOrNull)
          .whereType<StatusIcon>()
          .toSet(),
      iconSizes: {
        for (final e in ((j['iconSizes'] as Map?) ?? const {}).entries)
          if (_icon(e.key) != null && e.value is num) _icon(e.key)!: (e.value as num).toDouble(),
      },
      iconColors: {
        for (final e in ((j['iconColors'] as Map?) ?? const {}).entries)
          if (_icon(e.key) != null && e.value is int) _icon(e.key)!: Color(e.value as int),
      },
      showDate: j['showDate'] as bool? ?? false,
      dateFormat: DateFormatStyle.values.where((e) => e.name == j['dateFormat']).firstOrNull ?? d.dateFormat,
      dateStyle: DateTextStyle.values.where((e) => e.name == j['dateStyle']).firstOrNull ?? d.dateStyle,
      dataType: j['dataType'] as String? ?? d.dataType,
      trollEnabled: j['trollEnabled'] as bool? ?? false,
      trollPercent: (j['trollPercent'] as num?)?.toInt() ?? 100,
      trollTemplateId: j['trollTemplateId'] as String?,
      animationEnabled: j['animationEnabled'] as bool? ?? false,
      animationId: j['animationId'] as String?,
      animationSizeDp: (j['animationSizeDp'] as num?)?.toDouble() ?? d.animationSizeDp,
      notchEnabled: j['notchEnabled'] as bool? ?? false,
      notchId: j['notchId'] as String?,
      stickersEnabled: j['stickersEnabled'] as bool? ?? false,
      stickers: ((j['stickers'] as List?) ?? const [])
          .map(StickerPlacement.fromJson)
          .whereType<StickerPlacement>()
          .toList(),
      petsEnabled: j['petsEnabled'] as bool? ?? false,
      pets: ((j['pets'] as List?) ?? const []).whereType<String>().take(maxPets).toList(),
      petSizeDp: (j['petSizeDp'] as num?)?.toDouble() ?? d.petSizeDp,
      islandEnabled: j['islandEnabled'] as bool? ?? false,
      islandPendantId: j['islandPendantId'] as String?,
      islandShowPendant: j['islandShowPendant'] as bool? ?? true,
      islandLeftId: j['islandLeftId'] as String?,
      islandRightId: j['islandRightId'] as String?,
      islandResident: j['islandResident'] as bool? ?? true,
      islandCharging: j['islandCharging'] as bool? ?? true,
      islandOffsetX: (j['islandOffsetX'] as num?)?.toDouble() ?? 0,
      islandOffsetY: (j['islandOffsetY'] as num?)?.toDouble() ?? 0,
      islandScale: (j['islandScale'] as num?)?.toDouble() ?? 1,
    );
  }

  static StatusIcon? _icon(Object? name) => StatusIcon.values.where((e) => e.name == name).firstOrNull;
}
