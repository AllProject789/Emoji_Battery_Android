/// Persisted independently of editor drafts; action IDs also live in GestureSettings.kt.
class GestureConfig {
  const GestureConfig({
    this.enabled = false,
    this.tap = 'none',
    this.down = 'notifications',
    this.right = 'quick_settings',
    this.tapApp,
    this.downApp,
    this.rightApp,
  });
  final bool enabled;
  final String tap, down, right;
  final String? tapApp, downApp, rightApp;
  String action(String gesture) => switch (gesture) {
    'down' => down,
    'right' => right,
    _ => tap,
  };
  String? app(String gesture) => switch (gesture) {
    'down' => downApp,
    'right' => rightApp,
    _ => tapApp,
  };
  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'tap': tap,
    'down': down,
    'right': right,
    'tapApp': tapApp,
    'downApp': downApp,
    'rightApp': rightApp,
  };
  factory GestureConfig.fromJson(Map<String, dynamic> json) => GestureConfig(
    enabled: json['enabled'] == true,
    tap: json['tap'] as String? ?? 'none',
    down: json['down'] as String? ?? 'notifications',
    right: json['right'] as String? ?? 'quick_settings',
    tapApp: json['tapApp'] as String?,
    downApp: json['downApp'] as String?,
    rightApp: json['rightApp'] as String?,
  );
  GestureConfig withEnabled(bool value) => GestureConfig.fromJson({...toJson(), 'enabled': value});
  GestureConfig withAction(String gesture, String action, String? package) =>
      GestureConfig.fromJson({...toJson(), gesture: action, '${gesture}App': package});
}
