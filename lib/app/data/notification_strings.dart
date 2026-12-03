import 'package:get/get.dart';

/// Copy for the daily reminder (English text is the GetX key; other languages fall back to English until reviewed).
class NotificationStrings {
  NotificationStrings._();

  static String get channelName => ('Daily Reminder').tr;
  static String get channelDescription => ('Daily reminders to try new battery styles').tr;

  static String get oneHourTitle => ('Your next cute battery awaits 💖').tr;
  static String get oneHourBody => ('Pick a style and make your status bar smile.').tr;
  static String get exploreStyles => ('Explore styles').tr;
  static String get oneHourChannelName => ('Style reminder').tr;

  /// Rotating (title, body) pairs, pink and playful. One is picked per schedule pass.
  static const List<(String title, String body)> _messages = [
    ("Your battery is waiting 🔋", "Give your status bar a fresh emoji battery today!"),
    ("Pink & playful 💖", "Pick a cute battery theme and make your phone smile."),
    ("Sticker time ✨", "Drop a sparkly sticker on your screen in one tap."),
    ("Meet your new buddy 🐾", "A tiny pet is ready to walk across your screen."),
    ("Dynamic Island, but cuter 🏝️", "Try a swinging pendant under your island today."),
    ("Troll your friends 😜", "Show a fake 999% battery and watch their faces."),
  ];

  static int get messageCount => _messages.length;

  /// Translated message for [index] (wraps around).
  static (String title, String body) message(int index) {
    final m = _messages[index % _messages.length];
    return (m.$1.tr, m.$2.tr);
  }
}
