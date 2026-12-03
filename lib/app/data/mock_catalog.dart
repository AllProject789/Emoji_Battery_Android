import 'package:flutter/material.dart';

import '../model/catalog_item.dart';
import 'asset_index.dart';

/// Local mock catalog. Replace with a remote catalog later.
///
/// Asset naming convention (Codex must generate files at exactly these paths):
///   assets/images/batteries/{categoryId}/b_01.webp ... b_12.webp
///   assets/images/emojis/{categoryId}/e_01.webp ... e_12.webp
///   assets/images/backgrounds/bg_01.webp ... bg_36.webp
///   assets/images/troll/t_01.webp ... t_12.webp
///   assets/images/animations/a_01.webp ... a_06.webp  (static thumbs; Lottie later)
class MockCatalog {
  MockCatalog._();

  static const categories = <Category>[
    Category(id: 'trending', title: 'Trending', emoji: '🔥'),
    Category(id: 'christmas', title: 'Christmas'),
    Category(id: 'gta6', title: 'GTA 6'),
    Category(id: 'ninja', title: 'Ninja'),
    Category(id: 'cute', title: 'Cute'),
    Category(id: 'animal', title: 'Animal'),
    Category(id: 'fruit', title: 'Fruit'),
    Category(id: 'love', title: 'Love'),
    Category(id: 'nature', title: 'Nature'),
    Category(id: 'bunnies', title: 'Bunnies'),
    Category(id: 'ocean', title: 'Ocean'),
    Category(id: 'sweets', title: 'Sweets'),
    Category(id: 'space', title: 'Space'),
    Category(id: 'dino', title: 'Dino'),
    Category(id: 'halloween', title: 'Halloween'),
    Category(id: 'football', title: 'Football'),
    Category(id: 'kpop', title: 'K-Pop'),
    Category(id: 'food', title: 'Food'),
  ];

  static const _emojiSets = <String, List<String>>{
    'trending': ['🐻', '🐰', '🦊', '🐱', '🐼', '🐥', '🦄', '🐸', '🐨', '🐹', '🐯', '🐶'],
    'christmas': ['🎅', '🎄', '🎁', '⛄', '🦌', '🍬', '🍪', '❄️', '🔔', '🧦', '🎀', '🤶'],
    'gta6': ['🌴', '🏎️', '🦩', '🕶️', '💵', '🐊', '🚨', '🚤', '⛓️', '🪖', '🌅', '💎'],
    'ninja': ['🥷', '⭐', '📜', '🎌', '😷', '🍜', '🦊', '🏮', '🍙', '🌟', '🗡️', '🌸'],
    'cute': ['💖', '🌸', '🍓', '🎀', '🧁', '🌈', '⭐', '🍭', '☁️', '🦋', '💫', '🍑'],
    'animal': ['🐶', '🐱', '🐭', '🐹', '🐰', '🦊', '🐻', '🐼', '🐨', '🐯', '🦁', '🐮'],
    'halloween': ['🎃', '👻', '🦇', '🕷️', '🧙', '💀', '🕸️', '🍬', '🧛', '🌙', '🔮', '🐈‍⬛'],
    'football': ['⚽', '🏆', '🥅', '👟', '🏟️', '🎽', '🥇', '📣', '🧤', '🎯', '🔥', '⭐'],
    'kpop': ['🎤', '💜', '🎧', '✨', '💃', '🎶', '🌟', '💗', '🪩', '📸', '🎵', '👑'],
    'food': ['🍩', '🍕', '🍔', '🍟', '🍦', '🍰', '🍉', '🍜', '🍣', '🧋', '🍪', '🥐'],
    'fruit': ['🍉', '🍓', '🍍', '🍌', '🍒', '🍊', '🍇', '🍑', '🍋', '🥝', '🍎', '🫐'],
    'love': ['💖', '💌', '🌹', '🏹', '🎈', '🎁', '💍', '🍫', '🧸', '🕊️', '🔒', '💐'],
    'nature': ['🌸', '🌻', '🍄', '🍃', '🌳', '🌵', '🌈', '⛰️', '🌊', '🍀', '🦋', '🌼'],
    'bunnies': ['🐰', '🐇', '🥕', '🎀', '🌸', '🎈', '☁️', '⭐', '🍓', '🧸', '🌙', '💖'],
    'ocean': ['🐳', '🐬', '🪼', '🐙', '🦀', '🐢', '🐠', '⭐', '🦈', '🐚', '🧜', '🌊'],
    'sweets': ['🍩', '🧁', '🍦', '🍭', '🍬', '🍰', '🍪', '🍫', '🍡', '🧇', '🍮', '🍧'],
    'space': ['🚀', '🪐', '👽', '🌙', '⭐', '☄️', '🛰️', '🤖', '🌌', '☀️', '🔭', '👩‍🚀'],
    'dino': ['🦖', '🦕', '🥚', '🌋', '🌴', '🦴', '🐊', '🐢', '🦎', '🍃', '🐾', '🪨'],
  };

  /// Sticker library (Sticker screen). Drop-in folders: assets/images/stickers/{category}/ — any
  /// `.gif` / `.webp` (animated) or `.png` inside is listed (natural sort; an animated file replaces the
  /// PNG with the same name). A new category folder only needs a pubspec.yaml entry.
  static const _builtInStickerCategories = <Category>[
    Category(id: 'chibi', title: 'Chibi'),
    Category(id: 'common', title: 'Common'),
    Category(id: 'festival', title: 'Festival'),
    Category(id: 'sports', title: 'Sports'),
    Category(id: 'pets', title: 'Pets'),
  ];

  static const _stickerRoot = 'assets/images/stickers/';

  static List<Category> get stickerCategories {
    final known = {'love', for (final c in _builtInStickerCategories) c.id}; // Love is retired, assets retained.
    return [
      ..._builtInStickerCategories,
      for (final dir in AssetIndex.subdirs(_stickerRoot))
        if (!known.contains(dir)) Category(id: dir, title: _stickerCategoryTitles[dir] ?? _titleCase(dir)),
    ];
  }

  /// Folder names _titleCase can't capitalize right (digits / acronyms).
  static const _stickerCategoryTitles = <String, String>{'gta6': 'GTA 6'};

  static String _titleCase(String id) => id
      .split(RegExp(r'[_\- ]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');

  static const _stickerSets = <String, List<String>>{
    'chibi': ['🏮', '👋', '🎈', '📖', '🛹', '👘', '🍦', '💃', '😴', '☂️', '🩰', '🚀'],
    'love': ['💗', '💌', '💘', '🌹', '💝', '💞', '🧸', '💍', '🍫', '💐', '💓', '🥰'],
    'festival': ['🏮', '🥮', '⭐', '🪔', '🎆', '🎄', '🎅', '⛄', '🎃', '🐰', '🧧', '🐉'],
    'sports': ['⚽', '⚽', '🏆', '😄', '🧤', '🏀', '🏏', '🎾', '🏃', '🏊', '🚴', '🥇'],
    'pets': ['🐱', '🐶', '🐰', '🐹', '🦜', '🐢', '🐟', '🦊', '🐼', '🐨', '🦄', '🐧'],
    'gta6': ['🌴', '🏎️', '🦩', '🕶️', '💵', '🐊', '🚨', '🚤', '⛓️', '🪖', '🌅', '💎'],
  };

  static final Map<String, List<CatalogItem>> _stickerCache = {};

  static List<CatalogItem> _allStickers(String categoryId) =>
      _stickerCache[categoryId] ??= _discoverStickers(categoryId) ?? _generatedStickers(categoryId);

  /// Nine items per picker category. Common borrows the last three from these sets,
  /// retaining original IDs/assets so saved placements and selection checks keep working.
  static List<CatalogItem> stickers(String categoryId) {
    if (categoryId == 'common') {
      return [
        for (final source in ['festival', 'sports', 'gta6']) ..._allStickers(source).skip(9).take(3),
      ];
    }
    return _allStickers(categoryId).take(9).toList();
  }

  /// Files found in the category folder (null when the folder is empty → generated slots).
  /// Id = `sticker_<category>_<file name without s_ prefix>` so s_01.png and s_01.gif keep the id
  /// that saved configs already use.
  static List<CatalogItem>? _discoverStickers(String categoryId) {
    final files = AssetIndex.imagesIn('$_stickerRoot$categoryId/');
    if (files.isEmpty) return null;
    final glyphs = _stickerSets[categoryId] ?? _stickerSets['chibi']!;
    return [
      for (var i = 0; i < files.length; i++)
        CatalogItem(
          id: 'sticker_${categoryId}_${AssetIndex.baseName(files[i]).replaceFirst(RegExp(r'^s_'), '')}',
          kind: ItemKind.emoji,
          categoryId: categoryId,
          assetPath: files[i],
          fallbackEmoji: glyphs[i % glyphs.length],
          color: _palette[(i + 1) % _palette.length],
        ),
    ];
  }

  /// Pet On Screen library. Drop-in folders: assets/images/pets/{category}/ — walking GIF / animated
  /// WebP (facing RIGHT; the overlay mirrors them when walking left) or PNG (overlay hops it).
  static const _petRoot = 'assets/images/pets/';

  /// Overrides for folder names _titleCase can't capitalize right (acronyms, years).
  static const _petCategoryTitles = <String, String>{
    'christmas': 'Christmas',
    'wc2026': 'WC 2026',
    'players': 'Players',
    'animal': 'Animal',
  };

  /// Tab order in the pet pickers: these first (Christmas is 2nd), any new folder after them alphabetically.
  static const _petCategoryOrder = ['players', 'christmas', 'wc2026'];

  static List<Category> get petCategories {
    final found = AssetIndex.subdirs(_petRoot).where((id) => id != 'cute').toList()
      ..sort((a, b) {
        int rank(String id) {
          final i = _petCategoryOrder.indexOf(id);
          return i < 0 ? _petCategoryOrder.length : i;
        }

        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.compareTo(b);
      });
    // AssetIndex initializes before the app starts; keep controller-only tests safe too.
    if (found.isEmpty) return const [Category(id: 'christmas', title: 'Christmas')];
    return [for (final dir in found) Category(id: dir, title: _petCategoryTitles[dir] ?? _titleCase(dir))];
  }

  static final Map<String, List<CatalogItem>> _petCache = {};

  static List<CatalogItem> pets(String categoryId) => _petCache[categoryId] ??= () {
    final files = AssetIndex.imagesIn('$_petRoot$categoryId/');
    if (files.isEmpty) {
      // Until pet art lands: the status-bar animation pets (static PNGs, hopped by the overlay).
      return [
        for (final a in animations)
          CatalogItem(
            id: 'pet_${categoryId}_${a.id}',
            kind: ItemKind.animation,
            categoryId: categoryId,
            assetPath: a.assetPath,
            fallbackEmoji: a.fallbackEmoji,
            color: a.color,
            name: a.name,
          ),
      ];
    }
    const glyphs = ['🐱', '🐶', '🐰', '🐻', '🦄', '🐥', '🐹', '🐼', '🦊', '🐸'];
    return [
      for (var i = 0; i < files.length; i++)
        CatalogItem(
          id: 'pet_${categoryId}_${AssetIndex.baseName(files[i])}',
          kind: ItemKind.animation,
          categoryId: categoryId,
          assetPath: files[i],
          fallbackEmoji: glyphs[i % glyphs.length],
          color: _palette[i % _palette.length],
        ),
    ];
  }();

  /// Dynamic Island pendants (hang under the island). Drop-in folders: assets/images/pendants/{category}/
  /// (GIF / animated WebP / PNG). Until those exist: our pets + chibi stickers (reusing their ids).
  static const _pendantRoot = 'assets/images/pendants/';

  static List<Category> get pendantCategories {
    final found = AssetIndex.subdirs(_pendantRoot);
    if (found.isEmpty) {
      return const [Category(id: 'pets', title: 'Pets', emoji: '🐾'), Category(id: 'chibi', title: 'Chibi')];
    }
    return [for (final dir in found) Category(id: dir, title: _titleCase(dir))];
  }

  static List<CatalogItem> pendants(String categoryId) {
    final files = AssetIndex.imagesIn('$_pendantRoot$categoryId/');
    if (files.isEmpty) return categoryId == 'pets' ? animations : stickers('chibi');
    const glyphs = ['🎀', '💗', '⭐', '🐰', '🌸', '🍓'];
    return [
      for (var i = 0; i < files.length; i++)
        CatalogItem(
          id: 'pendant_${categoryId}_${AssetIndex.baseName(files[i])}',
          kind: ItemKind.animation,
          categoryId: categoryId,
          assetPath: files[i],
          fallbackEmoji: glyphs[i % glyphs.length],
          color: _palette[i % _palette.length],
        ),
    ];
  }

  static List<CatalogItem> _generatedStickers(String categoryId) {
    final glyphs = _stickerSets[categoryId] ?? _stickerSets['chibi']!;
    return List.generate(glyphs.length, (i) {
      return CatalogItem(
        id: 'sticker_${categoryId}_${_n(i)}',
        kind: ItemKind.emoji,
        categoryId: categoryId,
        assetPath: 'assets/images/stickers/$categoryId/s_${_n(i)}.webp',
        fallbackEmoji: glyphs[i],
        color: _palette[(i + 1) % _palette.length],
      );
    });
  }

  static const _palette = <Color>[
    Color(0xFFFF8FC7),
    Color(0xFFB98BFF),
    Color(0xFF7FD6FF),
    Color(0xFF8BE3A8),
    Color(0xFFFFD36E),
    Color(0xFFFFA48F),
  ];

  static String _n(int i) => (i + 1).toString().padLeft(2, '0');

  /// Trending = its own first 2 batteries + one hand-picked battery from other categories
  /// (category → 0-based index). Picked ones are hidden from their source category (no repeats).
  static const _trendingOwn = 2;
  static const _trendingPicks = <MapEntry<String, int>>[
    MapEntry('animal', 7),
    MapEntry('fruit', 9),
    MapEntry('love', 3),
    MapEntry('nature', 7),
    MapEntry('bunnies', 3),
    MapEntry('ocean', 11),
    MapEntry('sweets', 10),
    MapEntry('halloween', 11),
  ];

  /// Other hidden art (near-duplicates): space b_09 (robot ≈ astronaut b_01).
  static const _hiddenBatteries = <String, Set<int>>{
    'space': {8},
  };

  static List<CatalogItem> batteries(String categoryId) {
    final emojis = _emojiSets[categoryId] ?? _emojiSets['trending']!;
    if (categoryId == 'trending') {
      return [
        for (var i = 0; i < _trendingOwn; i++) _battery('trending', emojis, i),
        for (final p in _trendingPicks) _battery(p.key, _emojiSets[p.key]!, p.value, shownIn: 'trending'),
      ];
    }
    final hidden = {
      ...?_hiddenBatteries[categoryId],
      for (final p in _trendingPicks)
        if (p.key == categoryId) p.value,
    };
    return [
      for (var i = 0; i < emojis.length; i++)
        if (!hidden.contains(i)) _battery(categoryId, emojis, i),
    ];
  }

  static CatalogItem _battery(String categoryId, List<String> emojis, int i, {String? shownIn}) {
    return CatalogItem(
      id: 'battery_${categoryId}_${_n(i)}',
      kind: ItemKind.battery,
      categoryId: shownIn ?? categoryId,
      assetPath: 'assets/images/batteries/$categoryId/b_${_n(i)}.webp',
      fallbackEmoji: emojis[i],
      color: _palette[i % _palette.length],
    );
  }

  static List<CatalogItem> emojis(String categoryId) {
    final emojis = _emojiSets[categoryId] ?? _emojiSets['trending']!;
    return List.generate(emojis.length, (i) {
      return CatalogItem(
        id: 'emoji_${categoryId}_${_n(i)}',
        kind: ItemKind.emoji,
        categoryId: categoryId,
        assetPath: 'assets/images/emojis/$categoryId/e_${_n(i)}.webp',
        fallbackEmoji: emojis[i],
        color: _palette[(i + 2) % _palette.length],
      );
    });
  }

  static final backgrounds = List.generate(36, (i) {
    const skies = [
      '☁️', '⭐', '🌙', '🌸', '🌈', '❄️', '🍀', '🌊', '🔥', '💜', '🍬', '☀️', // 1–12
      '🌅', '🌼', '🔮', '🫧', '🌊', '🌌', '🌸', '🍁', '🪐', '💗', '🌧️', '❄️', // 13–24
      '🦋', '🎈', '🌈', '🍦', '🐾', '🐰', '🍋', '🍓', '✨', '🌌', '🐚', '🪲', // 25–36
    ];
    return CatalogItem(
      id: 'bg_${_n(i)}',
      kind: ItemKind.background,
      categoryId: 'background',
      assetPath: 'assets/images/backgrounds/bg_${_n(i)}.webp',
      fallbackEmoji: skies[i],
      color: _palette[i % _palette.length],
    );
  });

  static final trollTemplates = List.generate(12, (i) {
    const e = ['🐧', '🐻', '🐰', '🐥', '🐱', '🐶', '🦊', '🐼', '🐸', '🐨', '🐹', '🐯'];
    return CatalogItem(
      id: 'troll_${_n(i)}',
      kind: ItemKind.troll,
      categoryId: 'troll',
      assetPath: 'assets/images/troll/t_${_n(i)}.webp',
      fallbackEmoji: e[i],
      color: _palette[i % _palette.length],
    );
  });

  static final animations = List.generate(6, (i) {
    const e = ['🐱', '🐶', '🐰', '🐻', '🦄', '🐥'];
    const names = ['Sleepy Cat', 'Happy Dog', 'Bunny Hop', 'Bear Wave', 'Unicorn', 'Chick Dance'];
    return CatalogItem(
      id: 'anim_${_n(i)}',
      kind: ItemKind.animation,
      categoryId: 'animation',
      assetPath: 'assets/images/animations/a_${_n(i)}.webp',
      fallbackEmoji: e[i],
      color: _palette[i % _palette.length],
      name: names[i],
    );
  });

  static final notches = List.generate(8, (i) {
    const e = ['🐱', '🎀', '💖', '🐰', '⭐', '🌸', '🐻', '🦋'];
    return CatalogItem(
      id: 'notch_${_n(i)}',
      kind: ItemKind.notch,
      categoryId: 'notch',
      assetPath: 'assets/images/notch/n_${_n(i)}.webp',
      fallbackEmoji: e[i],
      color: _palette[i % _palette.length],
    );
  });

  /// Find any item by id across the catalog.
  static CatalogItem? byId(String id) {
    for (final c in categories) {
      for (final it in [...batteries(c.id), ...emojis(c.id)]) {
        if (it.id == id) return it;
      }
    }
    // Include retired/hidden stickers: limiting the picker must not invalidate saved overlay placements.
    for (final categoryId in {'love', ...stickerCategories.where((c) => c.id != 'common').map((c) => c.id)}) {
      for (final it in _allStickers(categoryId)) {
        if (it.id == id) return it;
      }
    }
    if (id.startsWith('pendant_')) {
      for (final c in pendantCategories) {
        for (final it in pendants(c.id)) {
          if (it.id == id) return it;
        }
      }
    }
    if (id.startsWith('pet_')) {
      // Cute is retired from the picker; saved selections still resolve their bundled art.
      if (id.startsWith('pet_cute_')) {
        for (final it in pets('cute')) {
          if (it.id == id) return it;
        }
      }
      for (final c in petCategories) {
        for (final it in pets(c.id)) {
          if (it.id == id) return it;
        }
      }
    }
    for (final it in [...backgrounds, ...trollTemplates, ...animations, ...notches]) {
      if (it.id == id) return it;
    }
    return null;
  }
}
