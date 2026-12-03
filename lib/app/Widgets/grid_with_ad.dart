import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// A 3-column item grid with a full-width [ad] after the first [adAfter] items (Battery Troll / Notch: the Home
/// native layout after the first row). The ad owns its optional margins so failure leaves only the normal row gap.
/// [itemBuilder] receives the item's index in the full list.
class GridWithAd extends StatelessWidget {
  const GridWithAd({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.ad,
    this.adAfter = 3,
    this.crossAxisCount = 3,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final Widget ad;
  final int adAfter;
  final int crossAxisCount;

  Widget _grid(int start, int count) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: EdgeInsets.zero,
    itemCount: count,
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 10.h,
      crossAxisSpacing: 10.w,
    ),
    itemBuilder: (context, i) => itemBuilder(context, start + i),
  );

  @override
  Widget build(BuildContext context) {
    final head = itemCount < adAfter ? itemCount : adAfter;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _grid(0, head),
        ad,
        if (itemCount > head) ...[SizedBox(height: 10.h), _grid(head, itemCount - head)],
      ],
    );
  }
}
