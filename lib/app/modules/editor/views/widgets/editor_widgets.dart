import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../Widgets/custom_btn.dart';
import '../../../../Widgets/tap_effect.dart';
import '../../../../data/app_strings.dart';
import '../../../../data/editor_strings.dart';
import '../../../../model/catalog_item.dart';
import '../../../../model/status_bar_config.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_text_styles.dart';

/// Collapsible section: lilac header (icon · title · rotating chevron) + animated body.
/// [body] is only built while expanded.
class EditorSectionTile extends StatelessWidget {
  const EditorSectionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.body,
  });

  final IconData icon;
  final String title;
  final bool expanded;
  final VoidCallback onToggle;
  final WidgetBuilder body;

  /// Opening a section scrolls it to the top of the editor so its content is in focus.
  void _toggle(BuildContext context) {
    final opening = !expanded;
    onToggle();
    if (!opening) return;
    Future.delayed(AppMotion.fast, () {
      if (!context.mounted) return;
      Scrollable.ensureVisible(context, alignment: 0, duration: AppMotion.medium, curve: Curves.easeOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.medium,
      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadii.md.r)),
      // Border is painted ABOVE the tinted header so the fill can never cover or clip it.
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.md.r),
        border: Border.all(color: expanded ? AppColors.lilacStrong : AppColors.lilac, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TapEffect(
            onTap: () => _toggle(context),
            scale: 0.98,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              color: AppColors.surfaceTint,
              child: Row(
                children: [
                  Container(
                    width: 32.r,
                    height: 32.r,
                    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(10.r)),
                    child: Icon(icon, size: 19.r, color: AppColors.primary),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(child: Text(title, style: AppTextStyles.subtitle(fontSize: 17))),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: AppMotion.medium,
                    curve: Curves.easeOutCubic,
                    child: Icon(Icons.keyboard_arrow_down_rounded, size: 26.r, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AppMotion.medium,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 14.h),
                    child: Builder(builder: body),
                  ).animate().fadeIn(duration: AppMotion.medium)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Horizontally scrollable category tabs with a gradient underline on the selected one.
/// The selected tab is scrolled to the CENTER when the bar first appears (e.g. opened from a Home item in
/// "Fruit") and whenever the selection changes.
class CategoryTabs extends StatefulWidget {
  const CategoryTabs({super.key, required this.categories, required this.selectedId, required this.onSelect});

  final List<Category> categories;
  final String selectedId;
  final ValueChanged<String> onSelect;

  @override
  State<CategoryTabs> createState() => _CategoryTabsState();
}

class _CategoryTabsState extends State<CategoryTabs> {
  final _controller = ScrollController();
  late List<GlobalKey> _keys = _makeKeys();

  List<GlobalKey> _makeKeys() => List.generate(widget.categories.length, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    _centerSelected(animate: false);
  }

  @override
  void didUpdateWidget(covariant CategoryTabs old) {
    super.didUpdateWidget(old);
    if (old.categories.length != widget.categories.length) _keys = _makeKeys();
    if (old.selectedId != widget.selectedId) _centerSelected();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _centerSelected({bool animate = true}) {
    final i = widget.categories.indexWhere((c) => c.id == widget.selectedId);
    if (i < 0) return;
    // Tabs far outside the viewport are not built yet (no context) → jump near it first, then centre it.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      var ctx = _keys[i].currentContext;
      if (ctx == null && _controller.hasClients) {
        final approx = (_controller.position.maxScrollExtent * i / widget.categories.length).clamp(
          0.0,
          _controller.position.maxScrollExtent,
        );
        _controller.jumpTo(approx);
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        ctx = _keys[i].currentContext;
      }
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: animate ? AppMotion.medium : Duration.zero,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40.h,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        itemCount: widget.categories.length,
        separatorBuilder: (_, _) => SizedBox(width: 6.w),
        itemBuilder: (_, i) {
          final c = widget.categories[i];
          final selected = c.id == widget.selectedId;
          return GestureDetector(
            key: _keys[i],
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onSelect(c.id),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: AppMotion.fast,
                    style: AppTextStyles.subtitle(
                      fontSize: 15,
                      color: selected ? AppColors.primary : AppColors.textSecondary,
                    ),
                    child: Text(c.displayTitle),
                  ),
                  SizedBox(height: 4.h),
                  AnimatedContainer(
                    duration: AppMotion.medium,
                    curve: Curves.easeOutCubic,
                    height: 3.h,
                    width: selected ? 40.w : 0,
                    decoration: BoxDecoration(gradient: AppGradients.brand, borderRadius: BorderRadius.circular(2.r)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Grid of tiles with a "See more › / See less" toggle under it.
class ExpandableGrid extends StatelessWidget {
  const ExpandableGrid({
    super.key,
    required this.gridKey,
    required this.tiles,
    required this.showAll,
    required this.onToggleShowAll,
    this.onSeeMore,
    this.collapsedCount = 8,
    this.crossAxisCount = 4,
  });

  /// Changes when the tab changes → cross-fades the grid.
  final Object gridKey;
  final List<Widget> tiles;
  final bool showAll;
  final VoidCallback onToggleShowAll;

  /// When set, "See more" (collapsed state) calls this instead of expanding the grid in place (battery → details
  /// page). "See less" still collapses an expanded grid.
  final VoidCallback? onSeeMore;
  final int collapsedCount;
  final int crossAxisCount;

  @override
  Widget build(BuildContext context) {
    final visible = showAll ? tiles : tiles.take(collapsedCount).toList();
    return Column(
      children: [
        AnimatedSize(
          duration: AppMotion.medium,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: AppMotion.medium,
            layoutBuilder: (current, previous) =>
                Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
            child: GridView.count(
              key: ValueKey(gridKey),
              crossAxisCount: crossAxisCount,
              shrinkWrap: true,
              padding: EdgeInsets.symmetric(vertical: 4.h),
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10.r,
              crossAxisSpacing: 10.r,
              children: [
                for (var i = 0; i < visible.length; i++)
                  visible[i]
                      .animate(delay: AppMotion.stagger * (i % collapsedCount) * 0.5)
                      .fadeIn(duration: AppMotion.medium)
                      .scaleXY(begin: 0.9, curve: Curves.easeOutBack),
              ],
            ),
          ),
        ),
        if (tiles.length > collapsedCount) ...[
          SizedBox(height: 12.h),
          ViewMorePill(
            title: showAll ? EditorStrings.seeLess : AppStrings.seeMore,
            onPressed: showAll ? onToggleShowAll : (onSeeMore ?? onToggleShowAll),
          ),
        ],
      ],
    );
  }
}

/// "None" tile in the emoji grid (clears the emoji).
class NoneTile extends StatelessWidget {
  const NoneTile({super.key, required this.selected, required this.onTap});
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceTint : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.md.r),
          border: Border.all(color: selected ? AppColors.primary : AppColors.lilac, width: selected ? 2.5 : 1.5),
          boxShadow: selected ? AppShadows.glow : AppShadows.soft,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.block_rounded, size: 24.r, color: selected ? AppColors.primary : AppColors.textSecondary),
            Text(
              EditorStrings.none,
              style: AppTextStyles.caption(color: selected ? AppColors.primary : AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small sub-label inside a section body ("Percentage color").
class EditorLabel extends StatelessWidget {
  const EditorLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(text, style: AppTextStyles.subtitle(fontSize: 15))),
        ?trailing,
      ],
    );
  }
}

/// "Default sky" swatch shown before the colour swatches in the Theme section.
class SkySwatch extends StatelessWidget {
  const SkySwatch({super.key, required this.selected, required this.onTap});
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: AppMotion.fast,
            width: 32.r,
            height: 32.r,
            padding: EdgeInsets.all(3.r),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: selected ? AppColors.primary : AppColors.lilac, width: selected ? 2.5 : 1),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(gradient: AppGradients.sky, shape: BoxShape.circle),
            ),
          ),
          SizedBox(height: 2.h),
          Text(EditorStrings.defaultSky, style: AppTextStyles.caption(fontSize: 10)),
        ],
      ),
    );
  }
}

/// Customize Icon tile (target_app/icon_screens/00_grid): white rounded square with a purple icon,
/// label below. Tap opens the icon's own screen. Hidden icons are dimmed with an eye-off badge.
class CustomizeIconTile extends StatelessWidget {
  const CustomizeIconTile({super.key, required this.icon, required this.visible, required this.onTap});

  final StatusIcon icon;
  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapEffect(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedOpacity(
            duration: AppMotion.medium,
            opacity: visible ? 1 : 0.45,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 52.r,
                  height: 52.r,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(AppRadii.md.r),
                    boxShadow: AppShadows.soft,
                  ),
                  child: Icon(icon.icon, size: 28.r, color: AppColors.primary),
                ),
                if (!visible)
                  Positioned(
                    right: -4.r,
                    top: -4.r,
                    child: Container(
                      padding: EdgeInsets.all(2.r),
                      decoration: const BoxDecoration(color: AppColors.textSecondary, shape: BoxShape.circle),
                      child: Icon(Icons.visibility_off_rounded, size: 11.r, color: AppColors.white),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            icon.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(fontSize: 11.5, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
