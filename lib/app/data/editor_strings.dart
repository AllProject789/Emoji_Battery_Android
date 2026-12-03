import 'package:get/get.dart';

/// Copy for the Status Bar Custom editor (/editor).
class EditorStrings {
  EditorStrings._();

  static String get title => ('Status Bar Custom').tr;

  // Sections
  static String get size => ('Size').tr;
  static String get battery => ('Battery').tr;
  static String get emoji => ('Emoji').tr;
  static String get theme => ('Theme').tr;
  static String get customizeIcon => ('Customize Icon').tr;

  // Size
  static String get height => ('Height').tr;
  static String get leftMargin => ('Left Margin').tr;
  static String get rightMargin => ('Right Margin').tr;
  static String get batterySize => ('Battery size').tr;

  // Battery
  static String get showPercentage => ('Show percentage').tr;
  static String get percentageColor => ('Percentage color').tr;

  // Emoji
  static String get none => ('None').tr;
  static String get emojiSize => ('Emoji size').tr;

  // Theme
  static String get backgroundColor => ('Background color').tr;
  static String get backgroundTemplate => ('Template').tr;
  static String get seeMore => ('See More').tr;
  static String get backgroundsTitle => ('Backgrounds').tr;
  static String get defaultSky => ('Default').tr;

  // Customize icon
  static String get iconColor => ('Icon color').tr;
  static String get tapToCustomize => ('Tap an icon to customize it').tr;

  // Grid
  static String get seeLess => ('See less').tr;

  // Discard dialog
  static String get discardTitle => ('Discard changes?').tr;
  static String get discardMessage => ('Your edits haven\'t been applied yet. Leave without saving?').tr;
  static String get discard => ('Discard').tr;
  static String get keepEditing => ('Keep editing').tr;
}
