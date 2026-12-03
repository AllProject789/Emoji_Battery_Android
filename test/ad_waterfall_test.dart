import 'dart:convert';

import 'package:battery_customize/app/data/ad_ids.dart';
import 'package:battery_customize/app/data/ad_keys.dart';
import 'package:battery_customize/app/data/services/ad_waterfall.dart';
import 'package:battery_customize/app/data/services/remote_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every placement has three ID slots and an explicit bundled priority', () async {
    await RemoteConfigService.initialize();
    final bundled = jsonDecode(await rootBundle.loadString(RemoteConfigService.localAssetPath)) as Map;
    final priorities = bundled['googleAdsPriority'] as Map;
    for (final key in AdKey.values) {
      expect(AdIds.realByPlacement[key], hasLength(3), reason: key.key);
      expect(RemoteConfigService.getGoogleAdsPriorityForKey(key.key), [3], reason: key.key);
      expect(priorities[key.key], [3], reason: key.key);
      if (AdIds.isTestMode) {
        // Public Google test IDs are identical across tiers, so only request once.
        expect(AdIds.forPlacement(key), hasLength(1), reason: key.key);
      } else {
        final all = AdIds.realByPlacement[key]![2];
        expect(AdIds.forPlacement(key), all.isEmpty ? isEmpty : [all], reason: key.key);
      }
    }
  });

  test('priority reorders IDs and skips invalid, blank and duplicate entries', () {
    expect(orderAdUnitIds(['hi1', 'hi2', 'all'], [3, 1, 2]), ['all', 'hi1', 'hi2']);
    expect(orderAdUnitIds([' hi1 ', '', 'all'], [2, 9, 3]), ['all']);
    expect(orderAdUnitIds(['2', 'same', 'same'], [1, 2, 3]), ['same']);
  });

  test('priority selects only the requested tiers, including when selected IDs are blank', () {
    expect(orderAdUnitIds(['hi1', 'hi2', 'all'], [3]), ['all']);
    expect(orderAdUnitIds(['hi1', 'hi2', 'all'], [3, 2]), ['all', 'hi2']);
    expect(orderAdUnitIds(['hi1', 'hi2', 'all'], [1, 2, 3]), ['hi1', 'hi2', 'all']);
    expect(orderAdUnitIds(['hi1', 'hi2', ''], [3]), isEmpty);
    expect(orderAdUnitIds(['', 'hi2', 'all'], [1]), isEmpty);
    expect(orderAdUnitIds(['hi1', 'hi2', 'all'], [3, 3, 2, 0, 9]), ['all', 'hi2']);
  });

  test('blank future hi1 and hi2 tiers request the all ID directly', () async {
    final attempted = <String>[];
    final ids = orderAdUnitIds(['', '   ', 'all-id'], [1, 2, 3]);
    final result = await loadAdWaterfall<String>(
      ids: ids,
      isAllowed: () => true,
      load: (id, _) async {
        attempted.add(id);
        return id;
      },
    );
    expect(attempted, ['all-id']);
    expect(result, 'all-id');
    // Filling the first two slots in a later version preserves their order.
    expect(orderAdUnitIds(['hi1-id', 'hi2-id', 'all-id'], [1, 2, 3]), ['hi1-id', 'hi2-id', 'all-id']);
  });

  test('a placement with all three IDs blank makes no request and continues', () async {
    final result = await loadAdWaterfall<String>(
      ids: orderAdUnitIds(['', '', ''], [1, 2, 3]),
      isAllowed: () => true,
      load: (_, _) async => throw StateError('Blank ID must never be requested'),
    );
    expect(result, isNull);
  });

  for (final success in [0, 1, 2, -1]) {
    test('fallback stops at success index $success, or completes after all fail', () async {
      final attempted = <String>[];
      final result = await loadAdWaterfall<String>(
        ids: ['hi1', 'hi2', 'all'],
        isAllowed: () => true,
        load: (id, _) async {
          attempted.add(id);
          return attempted.length - 1 == success ? id : null;
        },
      );
      expect(attempted, ['hi1', 'hi2', 'all'].take(success < 0 ? 3 : success + 1));
      expect(result, success < 0 ? null : ['hi1', 'hi2', 'all'][success]);
    });
  }

  test('turning placement off during failure stops remaining requests', () async {
    var enabled = true;
    final attempted = <String>[];
    await loadAdWaterfall<String>(
      ids: ['hi1', 'hi2', 'all'],
      isAllowed: () => enabled,
      load: (id, _) async {
        attempted.add(id);
        enabled = false;
        return null;
      },
    );
    expect(attempted, ['hi1']);
  });

  test('timeout advances to next unit and disposes late success', () async {
    late void Function(String) completeFirst;
    final disposed = <String>[];
    final attempted = <String>[];
    final result = await loadAdWaterfall<String>(
      ids: ['hi1', 'hi2', 'all'],
      timeout: const Duration(milliseconds: 90),
      isAllowed: () => true,
      load: (id, wait) => requestAd<String>(
        timeout: wait,
        dispose: disposed.add,
        start: (loaded, failed) async {
          attempted.add(id);
          if (id == 'hi1') {
            completeFirst = loaded;
          } else {
            loaded(id);
          }
        },
      ),
    );
    completeFirst('late hi1');
    expect(result, 'hi2');
    expect(attempted, ['hi1', 'hi2']);
    expect(disposed, ['late hi1']);
  });

  test('bridge exceptions fail the current request and continue the chain', () async {
    final result = await loadAdWaterfall<String>(
      ids: ['hi1', 'hi2'],
      isAllowed: () => true,
      load: (id, wait) => requestAd<String>(
        timeout: wait,
        dispose: (_) {},
        start: (loaded, failed) async {
          if (id == 'hi1') throw Exception('SDK bridge failed');
          loaded(id);
        },
      ),
    );
    expect(result, 'hi2');
  });
}
