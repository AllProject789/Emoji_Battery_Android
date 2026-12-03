import 'package:get/get.dart';

/// Copy for the per-icon screen (/icon-settings), opened from the editor's Customize Icon grid.
class IconSettingsStrings {
  IconSettingsStrings._();

  static String show(String icon) => 'Show @icon'.trParams({'icon': icon});
  static String size(String icon) => '@icon Size'.trParams({'icon': icon});
  static String get iconSize => ('Icon Size').tr;
  static String get iconColor => ('Icon Color').tr;

  // Date & Time
  static String get showTime => ('Show Time').tr;
  static String get showDate => ('Show Date').tr;
  static String get dateFormat => ('Date Format').tr;
  static String get dateStyle => ('Date Style').tr;

  // Emotion
  static String get showEmotion => ('Show Emotion').tr;
  static String get emotionSize => ('Emotion Size').tr;
  static String get emotionStyle => ('Emotion Style').tr;

  // Data
  static String get dataType => ('Data Type').tr;

  // Animation
  static String get enableAnimation => ('Enable Animation').tr;
  static String get animationSize => ('Animation Size').tr;
  static String get animationStyle => ('Animation Style').tr;
}
