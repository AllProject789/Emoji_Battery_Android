import 'package:flutter/services.dart';

/// Index of bundled image assets, read once from Flutter's AssetManifest at startup.
/// Lets drop-in art folders (stickers, screen pets) be discovered without editing code:
/// put `*.gif` / `*.webp` (animated) or `*.png` into a folder that pubspec.yaml lists.
class AssetIndex {
  AssetIndex._();

  static const imageExtensions = ['.gif', '.webp', '.png'];

  /// dir (with trailing slash) → sorted file paths directly inside it.
  static final Map<String, List<String>> _files = {};

  static Future<void> init() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _files.clear();
      for (final path in manifest.listAssets()) {
        final lower = path.toLowerCase();
        if (!imageExtensions.any(lower.endsWith)) continue;
        final slash = path.lastIndexOf('/');
        (_files[path.substring(0, slash + 1)] ??= []).add(path);
      }
      for (final list in _files.values) {
        list.sort(_natural);
      }
    } catch (_) {
      // No manifest (tests) → callers fall back to their generated defaults.
    }
  }

  /// Image files directly in [dir] (e.g. `assets/images/stickers/chibi/`). When the same base name
  /// exists more than once (s_01.png + s_01.gif), the animated one wins.
  static List<String> imagesIn(String dir) {
    final d = dir.endsWith('/') ? dir : '$dir/';
    final byBase = <String, String>{};
    for (final path in _files[d] ?? const <String>[]) {
      final base = baseName(path);
      final current = byBase[base];
      if (current == null || _rank(path) < _rank(current)) byBase[base] = path;
    }
    return byBase.values.toList()..sort(_natural);
  }

  /// Sub-folder names of [dir] that contain images (e.g. sticker categories).
  static List<String> subdirs(String dir) {
    final d = dir.endsWith('/') ? dir : '$dir/';
    final names = <String>{};
    for (final key in _files.keys) {
      if (!key.startsWith(d) || key == d) continue;
      names.add(key.substring(d.length).split('/').first);
    }
    return names.toList()..sort();
  }

  /// File name without folder and extension.
  static String baseName(String path) {
    final name = path.substring(path.lastIndexOf('/') + 1);
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  static bool isAnimated(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.gif') || lower.endsWith('.webp');
  }

  /// The bundled standing frame for pet UI previews; keep the animated asset for the native overlay.
  static String petPreviewPath(String path) {
    final match = RegExp(r'^assets/images/pets/([^/]+)/([^/]+)\.[a-z]+$').firstMatch(path);
    if (match == null) return path;
    final dir = 'assets/images/pet_frames/${match[1]}/';
    final frame = '$dir${match[2]}_1.webp';
    return (_files[dir]?.contains(frame) ?? false) ? frame : path;
  }

  static int _rank(String path) {
    final lower = path.toLowerCase();
    return imageExtensions.indexWhere(lower.endsWith);
  }

  /// "s_2" before "s_10".
  static int _natural(String a, String b) {
    final re = RegExp(r'(\d+)|(\D+)');
    final pa = re.allMatches(a).map((m) => m.group(0)!).toList();
    final pb = re.allMatches(b).map((m) => m.group(0)!).toList();
    for (var i = 0; i < pa.length && i < pb.length; i++) {
      final na = int.tryParse(pa[i]);
      final nb = int.tryParse(pb[i]);
      final c = (na != null && nb != null) ? na.compareTo(nb) : pa[i].compareTo(pb[i]);
      if (c != 0) return c;
    }
    return pa.length.compareTo(pb.length);
  }
}
