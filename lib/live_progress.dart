export 'src/models.dart';

import 'live_progress_platform_interface.dart';

class LiveProgress {
  Future<String?> getPlatformVersion() {
    return LiveProgressPlatform.instance.getPlatformVersion();
  }
}
