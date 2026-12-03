import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../Widgets/tap_effect.dart';
import '../../../data/home_strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';

class _NavItem {
  const _NavItem(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// White rounded-top bottom bar: Home · Customize · Setting.
class MainBottomNav extends StatelessWidget {
  const MainBottomNav({super.key, required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  static List<_NavItem> get _items => [
    _NavItem(HomeStrings.navHome, Icons.home_outlined, Icons.home_rounded),
    _NavItem(HomeStrings.navCustomize, Icons.auto_fix_high_outlined, Icons.auto_fix_high_rounded),
    _NavItem(HomeStrings.navSetting, Icons.settings_outlined, Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72.h,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.lg.r)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: _NavButton(item: _items[i], active: i == index, onTap: () => onSelect(i)),
            ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.active, required this.onTap});

  final _NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final iconSize = 26.r;
    return TapEffect(
      onTap: onTap,
      scale: 0.9,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            scale: active ? 1.12 : 1,
            duration: AppMotion.medium,
            curve: Curves.easeOutBack,
            child: AnimatedSwitcher(
              duration: AppMotion.fast,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: active
                  ? ShaderMask(
                      key: const ValueKey('on'),
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (r) => AppGradients.brand.createShader(r),
                      child: Icon(item.activeIcon, size: iconSize, color: AppColors.white),
                    )
                  : Icon(item.icon, key: const ValueKey('off'), size: iconSize, color: AppColors.textSecondary),
            ),
          ),
          SizedBox(height: 2.h),
          AnimatedDefaultTextStyle(
            duration: AppMotion.fast,
            style: AppTextStyles.caption(fontSize: 13, color: active ? AppColors.secondary : AppColors.textSecondary),
            child: Text(item.label),
          ),
        ],
      ),
    );
  }
}
