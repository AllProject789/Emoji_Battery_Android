import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../data/services/overlay_service.dart';
import '../theme/app_colors.dart';

/// Real launcher icon of an installed app (native PNG, cached). Lilac tile while loading.
class AppLauncherIcon extends StatelessWidget {
  const AppLauncherIcon({super.key, required this.package, this.size = 40});

  final String package;

  /// Design px (scaled with .r).
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.r,
      height: size.r,
      child: FutureBuilder<Uint8List?>(
        future: OverlayService.appIcon(package),
        builder: (_, snap) {
          final bytes = snap.data;
          if (bytes == null) {
            return DecoratedBox(
              decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(AppRadii.sm.r)),
            );
          }
          return Image.memory(bytes, gaplessPlayback: true, fit: BoxFit.contain);
        },
      ),
    );
  }
}
