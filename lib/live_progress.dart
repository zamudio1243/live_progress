/// Android 16 Live Updates from Dart, with an ongoing notification as the
/// fallback on Android 15 and older.
library;

import 'dart:async';

import 'src/content_message.dart';
import 'src/messages.g.dart';
import 'src/models.dart';

export 'src/models.dart';

/// Shows and tracks Live Updates.
abstract final class LiveProgress {
  static final _host = LiveProgressHostApi();
  static final _handles = <int, LiveProgressHandle>{};
  static var _listening = false;

  /// Creates the notification channel. Call it again to rename the channel.
  static Future<void> configure({
    required String channelName,
    required AndroidIcon smallIcon,
  }) {
    _listen();
    return _host.configure(channelName, smallIcon.name);
  }

  static Future<LiveProgressAvailability> availability() async =>
      switch (await _host.availability()) {
        AvailabilityMessage.notificationsDenied =>
          LiveProgressAvailability.notificationsDenied,
        AvailabilityMessage.promotionDisabled =>
          LiveProgressAvailability.promotionDisabled,
        AvailabilityMessage.promoted => LiveProgressAvailability.promoted,
        AvailabilityMessage.notPromotedOnThisVersion =>
          LiveProgressAvailability.notPromotedOnThisVersion,
      };

  /// Asks for `POST_NOTIFICATIONS` on Android 13 and newer. Returns whether
  /// notifications are allowed.
  static Future<bool> requestPermission() => _host.requestPermission();

  /// Opens the screen where the person turns Live Updates on for the app, or
  /// the app's notification settings where that screen does not exist.
  static Future<void> openPromotionSettings() => _host.openPromotionSettings();

  /// Shows a Live Update.
  static Future<LiveProgressHandle> start(LiveProgressContent content) async {
    _listen();
    return _handle(await _host.start(toMessage(content)));
  }

  /// The Live Updates still on screen, for example after the app restarts.
  static Future<List<LiveProgressHandle>> active() async {
    _listen();
    return [for (final id in await _host.active()) _handle(id)];
  }

  static LiveProgressHandle _handle(int id) =>
      _handles.putIfAbsent(id, () => LiveProgressHandle._(id));

  static void _listen() {
    if (_listening) return;
    _listening = true;
    LiveProgressFlutterApi.setUp(_Events());
  }
}

/// One Live Update on screen.
final class LiveProgressHandle {
  LiveProgressHandle._(this.id);

  /// The Android notification id.
  final int id;

  final _events = StreamController<LiveProgressEvent>.broadcast();
  var _ended = false;

  /// Action taps, then one [LiveEnded] when the Live Update goes away.
  Stream<LiveProgressEvent> get events => _events.stream;

  /// Replaces what the notification shows. Does nothing after it ended.
  Future<void> update(LiveProgressContent content) async {
    if (_ended) return;
    await LiveProgress._host.update(id, toMessage(content));
  }

  /// Removes the notification, or shows [last] and removes it after
  /// [dismissAfter]. Without [dismissAfter], [last] stays until the person
  /// swipes it away.
  Future<void> end({LiveProgressContent? last, Duration? dismissAfter}) async {
    if (_ended) return;
    await LiveProgress._host.end(
      id,
      last == null ? null : toMessage(last),
      dismissAfter?.inMilliseconds,
    );
    _finish(LiveEndReason.app);
  }

  void _finish(LiveEndReason reason) {
    if (_ended) return;
    _ended = true;
    LiveProgress._handles.remove(id);
    _events
      ..add(LiveEnded(reason: reason))
      ..close();
  }
}

final class _Events implements LiveProgressFlutterApi {
  @override
  void onEvent(int id, EventKind kind, String? actionId) {
    final handle = LiveProgress._handles[id];
    if (handle == null) return;
    switch (kind) {
      case EventKind.actionPressed:
        handle._events.add(LiveActionPressed(actionId!));
      case EventKind.endedByAction:
        handle._finish(LiveEndReason.action);
      case EventKind.dismissed:
        handle._finish(LiveEndReason.dismissed);
    }
  }
}
