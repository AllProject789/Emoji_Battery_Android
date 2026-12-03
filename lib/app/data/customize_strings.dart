import 'package:get/get.dart';

/// Copy for the Customize tab and its sub-screens (Troll, Animation, Notch).
class CustomizeStrings {
  CustomizeStrings._();

  // Customize tab bento
  static String get statusBarTitle => ('Status Bar Customize').tr;
  static String get statusBarSubtitle => ('Change how your battery looks').tr;
  static String get customizeNow => ('Customize Now').tr;
  static String get notchTitle => ('Notch').tr;
  static String get notchSubtitle => ('Add Notch view to status bar').tr;
  static String get animationTitle => ('Animation').tr;
  static String get animationSubtitle => ('Animated pets on your status bar').tr;
  static String get trollTitle => ('Battery Troll').tr;
  static String get trollSubtitle => ('Fake Your Battery Level').tr;
  static String get trollMode => ('Troll mode').tr;

  // Battery Troll screen
  static String get trollHeader => ('Battery Troll').tr;
  static String get fakeLevel => ('Fake battery level').tr;
  static String get fakeLevelHint => ('Prank your friends — even 150% works 😜').tr;
  static String get templates => ('Templates').tr;
  static String get turnOffTroll => ('Turn off troll mode').tr;
  static String get trollOff => ('Troll mode turned off').tr;
  static const trollQuickValues = <int>[1, 50, 100, 150];

  // Animation screen
  static String get animationHeader => ('Animation').tr;
  static String get enableAnimation => ('Enable Animation').tr;
  static String get animationSize => ('Animation Size').tr;
  static String get animationStyle => ('Animation Style').tr;

  // Notch screen
  static String get notchHeader => ('Notch').tr;
  static String get enableNotch => ('Enable Notch').tr;
  static String get notchStyle => ('Notch Style').tr;
  static String get notchHint => ('A cute notch sits on top of your status bar.').tr;
}
