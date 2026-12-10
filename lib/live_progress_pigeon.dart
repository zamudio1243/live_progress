import 'package:flutter/foundation.dart';

import 'live_progress_platform_interface.dart';
import 'src/messages.g.dart';

/// An implementation of [LiveProgressPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonLiveProgress extends LiveProgressPlatform {
  /// Creates a new plugin implementation instance.
  PigeonLiveProgress({@visibleForTesting LiveProgressPluginApi? api})
    : _hostApi = api ?? LiveProgressPluginApi();

  final LiveProgressPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }
}
