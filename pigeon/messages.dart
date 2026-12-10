// Regenerate with: fvm dart run pigeon --input pigeon/messages.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'live_progress',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/io/github/zamudio1243/live_progress/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'io.github.zamudio1243.live_progress'),
  ),
)
enum BarKind { none, progress, indeterminate }

/// A flat copy of `LiveProgressContent`. A determinate bar is a progress bar
/// with one segment. Segment and point colors are ARGB, null for the default.
/// An action with a null id ends the Live Update.
class ContentMessage {
  ContentMessage({
    required this.title,
    required this.text,
    required this.chipText,
    required this.chipCountdownEpochMillis,
    required this.barKind,
    required this.barPosition,
    required this.segmentLengths,
    required this.segmentColors,
    required this.pointPositions,
    required this.pointColors,
    required this.trackerIcon,
    required this.startIcon,
    required this.endIcon,
    required this.actionIds,
    required this.actionLabels,
  });

  String title;
  String? text;
  String? chipText;
  int? chipCountdownEpochMillis;
  BarKind barKind;
  int barPosition;
  List<int> segmentLengths;
  List<int?> segmentColors;
  List<int> pointPositions;
  List<int?> pointColors;
  String? trackerIcon;
  String? startIcon;
  String? endIcon;
  List<String?> actionIds;
  List<String> actionLabels;
}

enum AvailabilityMessage {
  notificationsDenied,
  promotionDisabled,
  promoted,
  notPromotedOnThisVersion,
}

enum EventKind { actionPressed, endedByAction, dismissed }

@HostApi()
abstract class LiveProgressHostApi {
  void configure(String channelName, String smallIcon);

  AvailabilityMessage availability();

  @async
  bool requestPermission();

  void openPromotionSettings();

  /// Returns the id of the new Live Update.
  int start(ContentMessage content);

  void update(int id, ContentMessage content);

  void end(int id, ContentMessage? last, int? dismissAfterMillis);

  /// Ids of the Live Updates still on screen.
  List<int> active();
}

@FlutterApi()
abstract class LiveProgressFlutterApi {
  void onEvent(int id, EventKind kind, String? actionId);
}
