import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'live_progress_pigeon.dart';

abstract class LiveProgressPlatform extends PlatformInterface {
  /// Constructs a LiveProgressPlatform.
  LiveProgressPlatform() : super(token: _token);

  static final Object _token = Object();

  static LiveProgressPlatform _instance = PigeonLiveProgress();

  /// The instance of [LiveProgressPlatform] to use.
  ///
  /// Defaults to [PigeonLiveProgress].
  static LiveProgressPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [LiveProgressPlatform] when
  /// they register themselves.
  static set instance(LiveProgressPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
