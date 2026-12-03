import 'package:firebase_remote_config/firebase_remote_config.dart';

/// Small boundary so offline, cached and real-time behavior can be tested
/// without contacting the production Firebase project.
abstract interface class RemoteConfigSource {
  Future<void> configure(String bundledJson);
  String get activeJson;
  bool get hasRemoteValue;
  Stream<Set<String>> get updates;
  Future<void> fetchAndActivate();
  Future<void> activate();
}

/// Shared cross-app exchange-rate table for ad-revenue events (same key/shape as nutrition_tracker/Catsdoku):
/// `{"date": "...", "vnd": {"usd": 0.0000393, "inr": 0.0032, ...}}` — the 2nd key names the target currency.
const eventsCurrencyTableKey = 'EVENTS_CURRENCY_VALUE_TODAY_FACEBOOK';

class FirebaseConfigSource implements RemoteConfigSource {
  FirebaseConfigSource(this.parameterKey);
  final String parameterKey;
  final FirebaseRemoteConfig _remote = FirebaseRemoteConfig.instance;
  bool _initialFetch = true;

  @override
  Future<void> configure(String bundledJson) async {
    await _remote.setDefaults({parameterKey: bundledJson, eventsCurrencyTableKey: '{}'});
    await _remote.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 8),
        // A cold launch must fetch before ads, even if a previous fetch was less than an hour ago.
        minimumFetchInterval: Duration.zero,
      ),
    );
    await _remote.ensureInitialized();
  }

  @override
  String get activeJson => _remote.getString(parameterKey);
  @override
  bool get hasRemoteValue => _remote.getValue(parameterKey).source == ValueSource.valueRemote;
  @override
  Stream<Set<String>> get updates => _remote.onConfigUpdated.map((event) => event.updatedKeys);
  @override
  Future<void> fetchAndActivate() async {
    try {
      await _remote.fetchAndActivate();
    } finally {
      if (_initialFetch) {
        _initialFetch = false;
        // Subsequent resume refreshes retain the usual polling limit; real-time updates bypass it.
        await _remote.setConfigSettings(
          RemoteConfigSettings(
            fetchTimeout: const Duration(seconds: 8),
            minimumFetchInterval: const Duration(hours: 1),
          ),
        );
      }
    }
  }

  @override
  Future<void> activate() async => await _remote.activate();
}
