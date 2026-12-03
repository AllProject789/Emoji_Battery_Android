import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../data/home_strings.dart';
import '../../../data/mock_catalog.dart';
import '../../../model/catalog_item.dart';
import '../../home/widgets/open_item.dart';

/// Search Template: chips + recommend grid; typing filters by category id/title.
class TemplateSearchController extends GetxController {
  final textController = TextEditingController();
  final focusNode = FocusNode();
  final RxString query = ''.obs;

  /// "Most Searched" chips: category titles + alias tags (unique, every one has results).
  final List<String> chips = {
    for (final c in MockCatalog.categories) c.title,
    ...HomeStrings.searchAliases.keys,
  }.toList();

  final List<CatalogItem> recommended = MockCatalog.batteries('trending');

  bool get hasQuery => query.value.trim().isNotEmpty;

  /// Batteries of every category whose id, title or alias tag contains the query.
  List<CatalogItem> get results {
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final aliasHits = {
      for (final e in HomeStrings.searchAliases.entries)
        if ((e.key.toLowerCase().contains(q) || e.key.tr.toLowerCase().contains(q))) e.value,
    };
    return [
      for (final c in MockCatalog.categories)
        if (c.id.toLowerCase().contains(q) ||
            (c.title.toLowerCase().contains(q) || c.title.tr.toLowerCase().contains(q)) ||
            aliasHits.contains(c.id))
          ...MockCatalog.batteries(c.id),
    ];
  }

  void onChanged(String v) => query.value = v;

  void applyChip(String chip) {
    textController.text = chip;
    textController.selection = TextSelection.collapsed(offset: chip.length);
    query.value = chip;
    focusNode.unfocus();
  }

  void clear() {
    textController.clear();
    query.value = '';
  }

  Future<void> openItem(CatalogItem item) {
    focusNode.unfocus();
    return openCatalogItem(item);
  }

  @override
  void onClose() {
    textController.dispose();
    focusNode.dispose();
    super.onClose();
  }
}
