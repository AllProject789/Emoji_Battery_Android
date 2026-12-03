import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../Widgets/common_widgets.dart';
import '../../../Widgets/item_card.dart';
import '../../../Widgets/native_ad_card.dart';
import '../../../Widgets/simple_screen_header.dart';
import '../../../data/home_strings.dart';
import '../../../data/ad_keys.dart';
import '../../../model/catalog_item.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_icons.dart';
import '../../home/widgets/item_grid.dart';
import '../controllers/favorites_controller.dart';

/// Favourites grid; un-♡ an item and it shrinks out of the grid.
class FavoritesView extends GetView<FavoritesController> {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      safeBottom: false,
      bottomNavigationBar: SafeArea(
        top: false,
        child: NativeAdCard(
          margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
          placement: AdKey.nativeFavorites,
          height: 190,
        ),
      ),
      body: Column(
        children: [
          SimpleScreenHeader(title: HomeStrings.favoritesTitle),
          Expanded(child: _FavoritesGrid(controller: controller)),
        ],
      ),
    );
  }
}

class _FavoritesGrid extends StatefulWidget {
  const _FavoritesGrid({required this.controller});
  final FavoritesController controller;

  @override
  State<_FavoritesGrid> createState() => _FavoritesGridState();
}

class _FavoritesGridState extends State<_FavoritesGrid> {
  final _gridKey = GlobalKey<AnimatedGridState>();
  late final List<CatalogItem> _items = widget.controller.items;
  late bool _empty = _items.isEmpty;
  late final Worker _worker;
  Timer? _emptyTimer;

  @override
  void initState() {
    super.initState();
    _worker = ever(widget.controller.favoriteIds, (_) => _sync());
  }

  /// Diff the new favourites against what is shown and animate the changes.
  void _sync() {
    if (!mounted) return;
    final next = widget.controller.items;
    final nextIds = next.map((e) => e.id).toSet();
    final grid = _gridKey.currentState;

    for (var i = _items.length - 1; i >= 0; i--) {
      if (nextIds.contains(_items[i].id)) continue;
      final removed = _items.removeAt(i);
      grid?.removeItem(i, (_, a) => _tile(removed, a), duration: AppMotion.medium);
    }
    final shown = _items.map((e) => e.id).toSet();
    for (final item in next) {
      if (shown.contains(item.id)) continue;
      _items.add(item);
      grid?.insertItem(_items.length - 1, duration: AppMotion.medium);
    }

    _emptyTimer?.cancel();
    if (_items.isEmpty && !_empty) {
      // Let the last removal finish before swapping to the empty state.
      _emptyTimer = Timer(AppMotion.medium, () {
        if (mounted) setState(() => _empty = true);
      });
    } else if (_items.isNotEmpty && _empty) {
      setState(() => _empty = false);
    }
  }

  Widget _tile(CatalogItem item, Animation<double> a) {
    final curved = CurvedAnimation(parent: a, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
    return FadeTransition(
      opacity: a,
      child: ScaleTransition(
        scale: curved,
        child: ItemCard(item: item, onTap: () => widget.controller.openItem(item)),
      ),
    );
  }

  @override
  void dispose() {
    _worker.dispose();
    _emptyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.medium,
      child: _empty
          ? Center(
              key: ValueKey('empty'),
              child: SingleChildScrollView(
                child: EmptyState(
                  image: AppIcons.emptyFavorites,
                  fallbackEmoji: '💜',
                  title: HomeStrings.noFavoritesTitle,
                  body: HomeStrings.noFavoritesBody,
                ),
              ),
            )
          : AnimatedGrid(
              key: _gridKey,
              initialItemCount: _items.length,
              padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12.h,
                crossAxisSpacing: 12.w,
              ),
              itemBuilder: (_, i, a) => _tile(_items[i], a),
            ),
    );
  }
}
