import 'package:flutter_test/flutter_test.dart';
import 'package:live_progress/live_progress.dart';
import 'package:live_progress/live_progress_pigeon.dart';
import 'package:live_progress/live_progress_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockLiveProgressPlatform
    with MockPlatformInterfaceMixin
    implements LiveProgressPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final initialPlatform = LiveProgressPlatform.instance;

  test('PigeonLiveProgress is the default instance', () {
    expect(initialPlatform, isInstanceOf<PigeonLiveProgress>());
  });

  test('getPlatformVersion', () async {
    LiveProgress liveProgressPlugin = LiveProgress();
    MockLiveProgressPlatform fakePlatform = MockLiveProgressPlatform();
    LiveProgressPlatform.instance = fakePlatform;

    expect(await liveProgressPlugin.getPlatformVersion(), '42');
  });
}
