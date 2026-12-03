import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../Widgets/unlock_sheet.dart';
import '../../../data/mock_catalog.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';

/// Which layout an icon screen uses (matches docs/reference/target_app/icon_screens/).
enum IconScreenKind { basic, dateTime, emotion, data, animation }

/// Per-icon settings (size, colour, + extras for Date & Time / Emotion / Data / Animation).
///
/// Works on a COPY of the editor draft: ✓ returns it with `Get.back(result: config)`,
/// back returns nothing so the editor keeps its own draft. Nothing is applied here.
/// args: `{'icon': StatusIcon, 'config': StatusBarConfig}`
class IconSettingsController extends GetxController {
  late final StatusIcon icon;
  late final Rx<StatusBarConfig> draft;

  final emojis = <CatalogItem>[for (final c in MockCatalog.categories) ...MockCatalog.emojis(c.id)];
  final animations = MockCatalog.animations;

  IconScreenKind get kind => switch (icon) {
    StatusIcon.dateTime => IconScreenKind.dateTime,
    StatusIcon.emotion => IconScreenKind.emotion,
    StatusIcon.data => IconScreenKind.data,
    StatusIcon.animation => IconScreenKind.animation,
    _ => IconScreenKind.basic,
  };

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments is Map ? Get.arguments as Map : const {};
    icon = args['icon'] is StatusIcon ? args['icon'] as StatusIcon : StatusIcon.wifi;
    final config = args['config'] is StatusBarConfig ? args['config'] as StatusBarConfig : const StatusBarConfig();
    draft = config.obs;
  }

  StatusBarConfig get c => draft.value;
  void _edit(StatusBarConfig Function(StatusBarConfig c) f) => draft.value = f(draft.value);

  // ── Common ──────────────────────────────────────────────────────────────
  bool get visible => c.isIconVisible(icon);
  double get size => c.iconSizeOf(icon);
  Color get color => c.iconColorOf(icon);

  void setVisible(bool v) => _edit((c) {
    final hidden = {...c.hiddenIcons};
    v ? hidden.remove(icon) : hidden.add(icon);
    return c.copyWith(hiddenIcons: hidden);
  });

  void setSize(double v) => _edit((c) => c.copyWith(iconSizes: {...c.iconSizes, icon: v.roundToDouble()}));
  void setColor(Color v) => _edit((c) => c.copyWith(iconColors: {...c.iconColors, icon: v}));

  // ── Date & Time ─────────────────────────────────────────────────────────
  void setShowDate(bool v) => _edit((c) => c.copyWith(showDate: v));
  void setDateFormat(DateFormatStyle v) => _edit((c) => c.copyWith(dateFormat: v));
  void setDateStyle(DateTextStyle v) => _edit((c) => c.copyWith(dateStyle: v));

  // ── Emotion (uses the editor's emoji + emoji size) ──────────────────────
  void setEmotionSize(double v) => _edit((c) => c.copyWith(emojiSizeDp: v.roundToDouble()));
  void selectEmoji(CatalogItem item) => _edit((c) => c.copyWith(emojiId: item.id));

  // ── Data ────────────────────────────────────────────────────────────────
  void setDataType(String v) => _edit((c) => c.copyWith(dataType: v));

  // ── Animation ───────────────────────────────────────────────────────────
  CatalogItem get animationItem => animations.firstWhereOrNull((e) => e.id == c.animationId) ?? animations.first;

  void setAnimationEnabled(bool v) =>
      _edit((c) => c.copyWith(animationEnabled: v, animationId: c.animationId ?? animations.first.id));
  void setAnimationSize(double v) => _edit((c) => c.copyWith(animationSizeDp: v.roundToDouble()));

  Future<void> selectAnimation(CatalogItem item) async {
    if (!await ensureUnlocked(item)) return;
    _edit((c) => c.copyWith(animationId: item.id, animationEnabled: true));
  }

  // ── Done / back ─────────────────────────────────────────────────────────
  void done() => Get.back(result: draft.value);
}
