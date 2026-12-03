import '../../../data/ad_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/app_image.dart';
import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../Widgets/status_bar_preview.dart';
import '../../../Widgets/tap_effect.dart';
import '../../../data/icon_settings_strings.dart';
import '../../../model/catalog_item.dart';
import '../../../model/status_bar_config.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../controllers/icon_settings_controller.dart';
import '../../../data/services/tap_analytics.dart';

/// Per-icon screen (/icon-settings): header with the icon name + ✓, live preview, one card of settings,
/// native ad pinned at the bottom. Layout per icon matches docs/reference/target_app/icon_screens/.
class IconSettingsView extends GetView<IconSettingsController> {
  const IconSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      // Ad pinned at the bottom of the BODY (not Scaffold.bottomNavigationBar): the bottom bar sits on the
      // Scaffold's flat colour, which showed as a coloured band behind the ad instead of the page gradient.
      body: Column(
        children: [
          SimpleScreenHeader(
            title: controller.icon.label,
            trailing: IconButton(
              onPressed: controller.done,
              icon: TrackTap(
                'done',
                child: Icon(Icons.check_rounded, color: AppColors.primary, size: 30.r),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 12.h),
            child: Obx(() => StatusBarPreview(config: controller.draft.value, radius: AppRadii.pill)),
          ).animate().fadeIn(duration: AppMotion.medium).slideY(begin: -0.3, curve: Curves.easeOutCubic),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
              child: AppCard(
                padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 16.h),
                child: Obx(() => _body()),
              ).animate().fadeIn(duration: AppMotion.medium, delay: 60.ms).slideY(begin: 0.06),
            ),
          ),
          NativeAdCard(placement: AdKey.nativeIcon, height: 200, margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h)),
        ],
      ),
    );
  }

  Widget _body() => switch (controller.kind) {
    IconScreenKind.basic => _basic(),
    IconScreenKind.dateTime => _dateTime(),
    IconScreenKind.emotion => _emotion(),
    IconScreenKind.data => _data(),
    IconScreenKind.animation => _animation(),
  };

  // ── Layouts ───────────────────────────────────────────────────────────
  /// Airplane · Ringer · Hotspot · Wifi · Signal · Charge.
  Widget _basic() => _column([
    _SwitchRow(
      label: IconSettingsStrings.show(controller.icon.label),
      value: controller.visible,
      onChanged: controller.setVisible,
    ),
    ..._sizeAndColor(IconSettingsStrings.size(controller.icon.label)),
  ]);

  Widget _dateTime() {
    final c = controller.c;
    return _column([
      _SwitchRow(label: IconSettingsStrings.showTime, value: controller.visible, onChanged: controller.setVisible),
      _SwitchRow(label: IconSettingsStrings.showDate, value: c.showDate, onChanged: controller.setShowDate),
      ..._sizeAndColor(IconSettingsStrings.iconSize),
      _gap(16),
      BarLabel(IconSettingsStrings.dateFormat),
      _gap(10),
      for (final f in DateFormatStyle.values)
        Padding(
          padding: EdgeInsets.only(bottom: 8.h),
          child: _RadioRow(
            label: f.format(DateTime.now()),
            selected: c.dateFormat == f,
            onTap: () => controller.setDateFormat(f),
          ),
        ),
      _gap(8),
      BarLabel(IconSettingsStrings.dateStyle),
      _gap(10),
      Row(
        children: [
          for (final s in DateTextStyle.values) ...[
            if (s != DateTextStyle.values.first) SizedBox(width: 10.w),
            Expanded(
              child: _DateStyleCard(
                style: s,
                sample: c.dateFormat.format(DateTime.now()),
                selected: c.dateStyle == s,
                onTap: () => controller.setDateStyle(s),
              ),
            ),
          ],
        ],
      ),
    ]);
  }

  Widget _emotion() {
    final c = controller.c;
    return _column([
      _SwitchRow(label: IconSettingsStrings.showEmotion, value: controller.visible, onChanged: controller.setVisible),
      LabeledSlider(
        label: IconSettingsStrings.emotionSize,
        value: c.emojiSizeDp,
        min: 16,
        max: 40,
        onChanged: controller.setEmotionSize,
      ),
      _gap(8),
      BarLabel(IconSettingsStrings.emotionStyle),
      _gap(10),
      _ItemGrid(items: controller.emojis, selectedId: c.emojiId, onTap: controller.selectEmoji),
    ]);
  }

  Widget _data() {
    final c = controller.c;
    return _column([
      _SwitchRow(
        label: IconSettingsStrings.show(controller.icon.label),
        value: controller.visible,
        onChanged: controller.setVisible,
      ),
      ..._sizeAndColor(IconSettingsStrings.size(controller.icon.label)),
      _gap(16),
      BarLabel(IconSettingsStrings.dataType),
      _gap(10),
      GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 10.h,
        crossAxisSpacing: 10.w,
        childAspectRatio: 1.05,
        children: [
          for (final t in dataTypes)
            _ChoiceTile(selected: c.dataType == t, onTap: () => controller.setDataType(t), child: Text(t.tr)),
        ],
      ),
    ]);
  }

  Widget _animation() {
    final c = controller.c;
    return _column([
      _AnimationPreview(item: controller.animationItem, enabled: c.animationEnabled, size: c.animationSizeDp),
      _gap(8),
      _SwitchRow(
        label: IconSettingsStrings.enableAnimation,
        value: c.animationEnabled,
        onChanged: controller.setAnimationEnabled,
      ),
      LabeledSlider(
        label: IconSettingsStrings.animationSize,
        value: c.animationSizeDp.clamp(16, 48),
        min: 16,
        max: 48,
        onChanged: controller.setAnimationSize,
      ),
      _gap(8),
      BarLabel(IconSettingsStrings.animationStyle),
      _gap(10),
      _ItemGrid(
        items: controller.animations,
        selectedId: c.animationEnabled ? c.animationId : null,
        onTap: controller.selectAnimation,
      ),
    ]);
  }

  // ── Pieces ────────────────────────────────────────────────────────────
  List<Widget> _sizeAndColor(String sizeLabel) => [
    LabeledSlider(
      label: sizeLabel,
      value: controller.size,
      min: StatusBarConfig.minIconSizeDp,
      max: StatusBarConfig.maxIconSizeDp,
      onChanged: controller.setSize,
    ),
    _gap(8),
    BarLabel(IconSettingsStrings.iconColor),
    _gap(10),
    ColorSwatchRow(colors: ColorSwatchRow.defaults, selected: controller.color, onSelect: controller.setColor),
  ];

  Widget _column(List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);

  Widget _gap(double h) => SizedBox(height: h.h);
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTextStyles.subtitle(fontSize: 15))),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}

/// Date Format row: label + radio dot, pink border when selected.
class _RadioRow extends StatelessWidget {
  const _RadioRow({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      scale: 0.98,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceTint : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.md.r),
          border: Border.all(color: selected ? AppColors.primary : AppColors.lilac, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: AppTextStyles.subtitle(fontSize: 15))),
            AnimatedContainer(
              duration: AppMotion.fast,
              width: 22.r,
              height: 22.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.lilacStrong,
                  width: selected ? 6.r : 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Date Style card: the current date sample stacked, in the style's weight.
class _DateStyleCard extends StatelessWidget {
  const _DateStyleCard({required this.style, required this.sample, required this.selected, required this.onTap});
  final DateTextStyle style;
  final String sample;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ChoiceTile(
      selected: selected,
      onTap: onTap,
      height: 92.h,
      child: Text(
        sample.replaceAll(', ', ',\n').replaceAll(' ', '\n'),
        textAlign: TextAlign.center,
        maxLines: 3,
        // Font sample: system font (what the status bar uses), not the app's Baloo, so weights differ visibly.
        style: TextStyle(
          inherit: false,
          fontSize: 16.sp,
          height: 1.15,
          fontWeight: style.weight,
          color: selected ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
    );
  }
}

/// Square-ish selectable tile (Data Type, Date Style).
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({required this.selected, required this.onTap, required this.child, this.height});
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        height: height,
        alignment: Alignment.center,
        padding: EdgeInsets.all(6.r),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceTint : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.md.r),
          border: Border.all(color: selected ? AppColors.primary : AppColors.lilac, width: selected ? 2 : 1.5),
          boxShadow: selected ? AppShadows.soft : null,
        ),
        child: DefaultTextStyle.merge(
          style: AppTextStyles.subtitle(fontSize: 16, color: selected ? AppColors.primary : AppColors.textPrimary),
          child: child,
        ),
      ),
    );
  }
}

/// 3-column catalog grid (Emotion / Animation styles).
class _ItemGrid extends StatelessWidget {
  const _ItemGrid({required this.items, required this.selectedId, required this.onTap});
  final List<CatalogItem> items;
  final String? selectedId;
  final ValueChanged<CatalogItem> onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10.h,
        crossAxisSpacing: 10.w,
      ),
      itemBuilder: (_, i) => ItemCard(
        item: items[i],
        selected: items[i].id == selectedId,
        showFavorite: false,
        onTap: () => onTap(items[i]),
      ).animate(delay: AppMotion.stagger * i.clamp(0, 12)).fadeIn(duration: AppMotion.medium),
    );
  }
}

/// Animation: selected pet bouncing in a soft box (reference shows it above the switch).
class _AnimationPreview extends StatelessWidget {
  const _AnimationPreview({required this.item, required this.enabled, required this.size});
  final CatalogItem item;
  final bool enabled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 96.h,
      margin: EdgeInsets.only(top: 8.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(AppRadii.md.r),
        border: Border.all(color: AppColors.lilac, width: 1.5),
      ),
      alignment: Alignment.center,
      child: AnimatedOpacity(
        duration: AppMotion.medium,
        opacity: enabled ? 1 : 0.35,
        child: AnimatedSwitcher(
          duration: AppMotion.medium,
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: SizedBox(
            key: ValueKey(item.id),
            width: (size * 1.6).r,
            height: (size * 1.6).r,
            child: ItemThumb(item)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(begin: 0, end: -6, duration: 900.ms, curve: Curves.easeInOut),
          ),
        ),
      ),
    );
  }
}
