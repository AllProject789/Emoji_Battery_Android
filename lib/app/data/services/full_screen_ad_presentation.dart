import 'package:flutter/services.dart';

import 'overlay_service.dart';

/// Keeps the app's system bars and accessibility windows from covering a full-screen ad.
/// Interstitial, rewarded and app-open callers use immersive mode and restore edge-to-edge afterward.
Future<void> presentFullScreenAd({
  required Future<void> Function() show,
  required Future<void> closed,
  bool immersive = false,
}) async {
  try {
    await OverlayService.setFullScreenAdShowing(true);
    await SystemChrome.setEnabledSystemUIMode(immersive ? SystemUiMode.immersive : SystemUiMode.edgeToEdge);
    await show();
    await closed;
  } finally {
    try {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } finally {
      await OverlayService.setFullScreenAdShowing(false);
    }
  }
}
