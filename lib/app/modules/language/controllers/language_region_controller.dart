import 'dart:async';

import 'package:get/get.dart';

import '../../../data/language_strings.dart';

class LanguageRegionController extends GetxController {
  final regions = EnglishRegion.all;
  final selected = RxnString();
  final showHint = false.obs;
  Timer? _hintTimer;

  @override
  void onReady() {
    super.onReady();
    _hintTimer = Timer(const Duration(seconds: 2), () => showHint.value = true);
  }

  void select(String code) {
    if (!regions.any((region) => region.code == code)) return;
    _hintTimer?.cancel();
    showHint.value = false;
    selected.value = code;
  }

  void next() {
    final code = selected.value;
    if (code != null) Get.back(result: code);
  }

  @override
  void onClose() {
    _hintTimer?.cancel();
    super.onClose();
  }
}
