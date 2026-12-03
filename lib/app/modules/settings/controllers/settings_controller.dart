import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:share_plus/share_plus.dart';

import '../../../data/app_strings.dart';
import '../../../data/services/app_state_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/settings_strings.dart';
import '../../../data/paywall_placements.dart';
import '../../../helper/app_toast.dart';
import '../../../helper/paywall_flow.dart';
import '../../../routes/app_pages.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/app_urls.dart';
import '../../../data/services/ad_service.dart';

/// Setting tab (inside the main shell). Registered by MainShellBinding.
class SettingsController extends GetxController {
  final languageName = SettingsStrings.defaultLanguage.obs;
  final RxBool isOpeningPaywall = false.obs;

  /// "Ad Privacy Options" row: only when Google's consent SDK says this user must be able to change consent
  /// (EEA/UK/Switzerland etc.). Hidden for everyone else and for premium users.
  final RxBool showAdPrivacyRow = false.obs;

  @override
  void onInit() {
    super.onInit();
    _refreshLanguage();
    refreshAdPrivacyRow();
  }

  Future<void> refreshAdPrivacyRow() async {
    showAdPrivacyRow.value = await AdService.isPrivacyOptionsRequired();
  }

  Future<void> openAdPrivacyOptions() async {
    await AdService.showPrivacyOptionsForm();
    await refreshAdPrivacyRow();
  }

  void _refreshLanguage() {
    final code = StorageService.languageCode;
    languageName.value = SettingsStrings.languageNames[code] ?? SettingsStrings.defaultLanguage;
  }

  void setOverlayEnabled(bool enabled) => AppStateService.to.toggleOverlay(enabled);

  void openPremium() => presentPaywall(
    source: PaywallPlacements.settings,
    onLoadingChanged: (loading) => isOpeningPaywall.value = loading,
  );

  Future<void> openLanguage() async {
    await Get.toNamed(Routes.language, arguments: {'fromSettings': true});
    _refreshLanguage();
  }

  void openGesture() => Get.toNamed(Routes.gesture);

  void openNotAllowed() => Get.toNamed(Routes.notAllowed);

  void openPrivacy() => _openUrl(AppUrls.privacyPolicy);
  void openTerms() => _openUrl(AppUrls.termsOfUse);

  /// Opens in the browser; coming back is not a "return to the app" moment (no Welcome Back / app-open ad).
  Future<void> _openUrl(String url) async {
    AdService.maybe?.skipNextAppOpen();
    try {
      if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    showAppToast(AppStrings.comingSoon, success: false);
  }

  /// System share sheet with the Play Store link. Coming back is not a "return to the app" moment.
  Future<void> shareApp() async {
    AdService.maybe?.skipNextAppOpen();
    try {
      await SharePlus.instance.share(ShareParams(text: '${AppStrings.appName}\n${AppUrls.playStore}'));
    } catch (_) {
      showAppToast(AppStrings.comingSoon, success: false);
    }
  }

  /// Opens this app's Play Store page so the user can rate it.
  Future<void> rateUs() async {
    AdService.maybe?.skipNextAppOpen();
    try {
      await InAppReview.instance.openStoreListing();
    } catch (_) {
      _openUrl(AppUrls.playStore);
    }
  }
}
