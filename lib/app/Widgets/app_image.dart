import 'package:flutter/material.dart';

import '../model/catalog_item.dart';
import '../data/asset_index.dart';
import 'battery_glyph.dart';

/// Loads a bundled asset; if the file does not exist yet (Codex hasn't generated it),
/// renders [fallback] instead. Lets the UI work before real art lands.
class AppImage extends StatelessWidget {
  const AppImage(
    this.path, {
    super.key,
    required this.fallback,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.width,
    this.height,
  });

  final String path;
  final Widget fallback;
  final BoxFit fit;
  final Alignment alignment;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    // Decode at display size (not the 512px source) → fast first frame on low-RAM phones.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // Ignore infinite/NaN sizes (e.g. double.infinity for full-bleed) — toInt would throw.
    final w = (width != null && width!.isFinite) ? width : null;
    final h = (height != null && height!.isFinite) ? height : null;
    return Image.asset(
      path,
      cacheWidth: w != null ? (w * dpr).ceil() : null,
      cacheHeight: w == null && h != null ? (h * dpr).ceil() : null,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => SizedBox(width: width, height: height, child: fallback),
    );
  }
}

/// Thumbnail for any [CatalogItem]: real PNG if present, otherwise a drawn fallback
/// that matches the item kind (battery glyph, emoji bubble, gradient tile...).
class ItemThumb extends StatelessWidget {
  const ItemThumb(this.item, {super.key, this.size, this.staticPetPreview = false});

  final CatalogItem item;
  final double? size;
  final bool staticPetPreview;

  @override
  Widget build(BuildContext context) {
    return AppImage(
      staticPetPreview ? AssetIndex.petPreviewPath(item.assetPath) : item.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      fallback: _fallback(),
    );
  }

  Widget _fallback() {
    switch (item.kind) {
      case ItemKind.battery:
      case ItemKind.troll:
        return FittedBox(
          child: BatteryGlyph(
            color: item.color,
            emoji: item.fallbackEmoji,
            level: item.kind == ItemKind.troll ? 1.0 : 0.72,
            width: 64,
          ),
        );
      case ItemKind.background:
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: LinearGradient(
              colors: [item.color, item.color.withValues(alpha: 0.45)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Center(child: Text(item.fallbackEmoji, style: const TextStyle(fontSize: 18))),
        );
      case ItemKind.emoji:
      case ItemKind.animation:
      case ItemKind.notch:
        return FittedBox(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Text(item.fallbackEmoji, style: const TextStyle(fontSize: 40)),
          ),
        );
    }
  }
}
