import '../../../../Widgets/custom_btn.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../../Widgets/common_widgets.dart';
import '../../../../Widgets/item_card.dart';
import '../../../../data/editor_strings.dart';
import '../../../../data/mock_catalog.dart';
import '../../../../model/status_bar_config.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_text_styles.dart';
import '../../controllers/editor_controller.dart';
import 'editor_widgets.dart';

/// One collapsible section bound to [EditorController]. Rebuilds only itself.
class EditorSectionView extends GetView<EditorController> {
  const EditorSectionView(this.section, {super.key});
  final EditorSection section;

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => EditorSectionTile(
        icon: _icon,
        title: _title,
        expanded: controller.isExpanded(section),
        onToggle: () => controller.toggleSection(section),
        body: (_) => Obx(_body),
      ),
    );
  }

  IconData get _icon => switch (section) {
    EditorSection.size => Icons.open_in_full_rounded,
    EditorSection.battery => Icons.battery_charging_full_rounded,
    EditorSection.emoji => Icons.emoji_emotions_rounded,
    EditorSection.theme => Icons.palette_rounded,
    EditorSection.icons => Icons.tune_rounded,
  };

  String get _title => switch (section) {
    EditorSection.size => EditorStrings.size,
    EditorSection.battery => EditorStrings.battery,
    EditorSection.emoji => EditorStrings.emoji,
    EditorSection.theme => EditorStrings.theme,
    EditorSection.icons => EditorStrings.customizeIcon,
  };

  Widget _body() => switch (section) {
    EditorSection.size => _size(),
    EditorSection.battery => _battery(),
    EditorSection.emoji => _emoji(),
    EditorSection.theme => _theme(),
    EditorSection.icons => _icons(),
  };

  Widget _gap([double h = 12]) => SizedBox(height: h.h);

  Widget _size() {
    final c = controller.draft.value;
    return Column(
      children: [
        LabeledSlider(
          label: EditorStrings.height,
          value: c.heightDp,
          min: 24,
          max: 56,
          onChanged: controller.setHeight,
        ),
        LabeledSlider(
          label: EditorStrings.leftMargin,
          value: c.leftMarginDp,
          min: 0,
          max: 40,
          onChanged: controller.setLeftMargin,
        ),
        LabeledSlider(
          label: EditorStrings.rightMargin,
          value: c.rightMarginDp,
          min: 0,
          max: 40,
          onChanged: controller.setRightMargin,
        ),
        LabeledSlider(
          label: EditorStrings.batterySize,
          value: c.batterySizeDp,
          min: 24,
          max: 72,
          onChanged: controller.setBatterySize,
        ),
      ],
    );
  }

  Widget _battery() {
    final c = controller.draft.value;
    final tab = controller.batteryTab.value;
    final items = MockCatalog.batteries(tab);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CategoryTabs(categories: MockCatalog.categories, selectedId: tab, onSelect: controller.selectBatteryTab),
        _gap(10),
        ExpandableGrid(
          gridKey: 'battery_$tab',
          showAll: controller.batteryShowAll.value,
          onToggleShowAll: controller.batteryShowAll.toggle,
          onSeeMore: controller.openBatteryDetails,
          collapsedCount: EditorController.collapsedCount,
          tiles: [
            for (final it in items)
              ItemCard(
                showLock: false,
                item: it,
                padding: 2, // bigger art inside the same tile
                showFavorite: false,
                selected: it.id == c.batteryId,
                onTap: () => controller.selectBattery(it),
              ),
          ],
        ),
        _gap(16),
        EditorLabel(
          EditorStrings.showPercentage,
          trailing: Switch(value: c.showPercent, onChanged: controller.setShowPercent),
        ),
        _gap(4),
        AnimatedOpacity(
          duration: AppMotion.fast,
          opacity: c.showPercent ? 1 : 0.4,
          child: IgnorePointer(
            ignoring: !c.showPercent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EditorLabel(EditorStrings.percentageColor),
                _gap(8),
                ColorSwatchRow(
                  colors: ColorSwatchRow.defaults,
                  selected: c.percentColor,
                  onSelect: controller.setPercentColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _emoji() {
    final c = controller.draft.value;
    final tab = controller.emojiTab.value;
    final items = MockCatalog.emojis(tab);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CategoryTabs(categories: MockCatalog.categories, selectedId: tab, onSelect: controller.selectEmojiTab),
        _gap(10),
        ExpandableGrid(
          gridKey: 'emoji_$tab',
          showAll: controller.emojiShowAll.value,
          onToggleShowAll: controller.emojiShowAll.toggle,
          collapsedCount: EditorController.collapsedCount,
          tiles: [
            NoneTile(selected: c.emojiId == null, onTap: controller.clearEmoji),
            for (final it in items)
              ItemCard(
                showLock: false,
                item: it,
                padding: 4,
                showFavorite: false,
                selected: it.id == c.emojiId,
                onTap: () => controller.selectEmoji(it),
              ),
          ],
        ),
        _gap(12),
        LabeledSlider(
          label: EditorStrings.emojiSize,
          value: c.emojiSizeDp,
          min: 16,
          max: 40,
          onChanged: controller.setEmojiSize,
        ),
      ],
    );
  }

  Widget _theme() {
    final c = controller.draft.value;
    final isSky = c.backgroundColor == null && c.backgroundId == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BarLabel(EditorStrings.backgroundColor),
        _gap(10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkySwatch(selected: isSky, onTap: controller.useDefaultSky),
            SizedBox(width: 10.w),
            Expanded(
              child: ColorSwatchRow(
                colors: ColorSwatchRow.defaults,
                selected: c.backgroundColor,
                onSelect: controller.setBackgroundColor,
              ),
            ),
          ],
        ),
        _gap(16),
        Row(
          children: [
            Expanded(child: BarLabel(EditorStrings.backgroundTemplate)),
            ViewMorePill(title: EditorStrings.seeMore, onPressed: controller.openBackgrounds),
          ],
        ),
        _gap(10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          childAspectRatio: 1.7,
          mainAxisSpacing: 10.r,
          crossAxisSpacing: 10.r,
          children: [
            for (final it in MockCatalog.backgrounds.take(6))
              ItemCard(
                showLock: false,
                item: it,
                showFavorite: false,
                selected: it.id == c.backgroundId,
                onTap: () => controller.selectBackground(it),
              ),
          ],
        ),
      ],
    );
  }

  Widget _icons() {
    final c = controller.draft.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BarLabel(EditorStrings.iconColor),
        _gap(10),
        ColorSwatchRow(colors: ColorSwatchRow.defaults, selected: c.iconColor, onSelect: controller.setIconColor),
        _gap(14),
        Text(EditorStrings.tapToCustomize, style: AppTextStyles.body(fontSize: 12)),
        _gap(10),
        // Lilac panel of white icon tiles, like the reference; each tile opens its own screen.
        Container(
          padding: EdgeInsets.fromLTRB(8.w, 14.h, 8.w, 6.h),
          decoration: BoxDecoration(color: AppColors.surfaceTint, borderRadius: BorderRadius.circular(AppRadii.md.r)),
          child: GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            childAspectRatio: 0.8,
            mainAxisSpacing: 8.r,
            crossAxisSpacing: 4.r,
            children: [
              for (final i in StatusIcon.values)
                CustomizeIconTile(icon: i, visible: c.isIconVisible(i), onTap: () => controller.openIcon(i)),
            ],
          ),
        ),
      ],
    );
  }
}
