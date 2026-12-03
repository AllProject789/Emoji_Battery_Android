import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// What kind of content an item is.
enum ItemKind { battery, emoji, background, troll, animation, notch }

/// A content category, e.g. "Trending", "Halloween".
class Category {
  const Category({required this.id, required this.title, this.emoji});
  final String id;
  final String title;

  /// Optional leading emoji in the section title, e.g. 🔥 for Trending.
  final String? emoji;

  String get displayTitle => emoji == null ? title.tr : '$emoji ${title.tr}';
}

/// One selectable item (battery skin, emoji, background...).
///
/// [assetPath] points to the image that Codex generates (see docs/codex/ASSET_PROMPTS.md).
/// While the PNG does not exist yet, widgets fall back to [fallbackEmoji] + [color]
/// (see `AppImage` / `BatteryGlyph`), so the UI always renders.
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.kind,
    required this.categoryId,
    required this.assetPath,
    required this.fallbackEmoji,
    required this.color,
    this.isPremium = false,
    this.name,
  });

  final String id;
  final ItemKind kind;
  final String categoryId;
  final String assetPath;
  final String fallbackEmoji;
  final Color color;
  final bool isPremium;
  final String? name;
}
