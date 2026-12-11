import 'dart:ui' show Color;

import 'package:meta/meta.dart';

/// An Android drawable in the host app, named as in `R.drawable.<name>`.
///
/// The drawable must be a white shape on a transparent background.
@immutable
final class AndroidIcon {
  const AndroidIcon(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is AndroidIcon && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'AndroidIcon($name)';
}

/// What a Live Update shows.
///
/// A Live Update is always ongoing, never colorized, and always has a title,
/// so every [LiveProgressContent] can be promoted.
@immutable
final class LiveProgressContent {
  /// Throws an [ArgumentError] when [actions] has more than 3 entries.
  LiveProgressContent({
    required this.title,
    this.text,
    this.chip,
    this.bar,
    List<LiveAction> actions = const [],
  }) : actions = List.unmodifiable(actions) {
    if (actions.length > maxActions) {
      throw ArgumentError.value(
        actions.length,
        'actions',
        'A Live Update shows at most $maxActions actions',
      );
    }
  }

  static const maxActions = 3;

  final String title;
  final String? text;
  final LiveChip? chip;
  final LiveBar? bar;
  final List<LiveAction> actions;
}

/// What the status bar chip shows.
@immutable
sealed class LiveChip {
  const LiveChip();

  /// Text in the chip. Android cuts text that is too wide for the chip.
  const factory LiveChip.text(String text) = LiveChipText;

  /// A timer in the chip that counts down to [until].
  const factory LiveChip.countdown(DateTime until) = LiveChipCountdown;
}

final class LiveChipText extends LiveChip {
  const LiveChipText(this.text);

  final String text;
}

final class LiveChipCountdown extends LiveChip {
  const LiveChipCountdown(this.until);

  final DateTime until;
}

/// The progress bar of a Live Update.
@immutable
sealed class LiveBar {
  const LiveBar();

  /// A bar filled up to [position] out of [max].
  ///
  /// Throws an [ArgumentError] unless `0 < max` and `0 <= position <= max`.
  factory LiveBar.determinate({required int position, required int max}) =
      LiveBarDeterminate;

  /// A bar made of [segments], filled up to [position], with [points] marked
  /// on it and [tracker] drawn at [position].
  ///
  /// Throws an [ArgumentError] when [segments] is empty or has more than
  /// [maxSegments] entries, a segment is not longer than 0, [points] has more
  /// than [maxPoints] entries, or [position] or a point lies outside the total
  /// length.
  factory LiveBar.segmented({
    required int position,
    required List<LiveSegment> segments,
    List<LivePoint> points,
    AndroidIcon? tracker,
    AndroidIcon? start,
    AndroidIcon? end,
  }) = LiveBarSegmented;

  /// A bar that moves without showing how far along it is.
  const factory LiveBar.indeterminate() = LiveBarIndeterminate;

  /// The most segments a [LiveBar.segmented] bar takes. Android merges more
  /// into one.
  static const maxSegments = 10;

  /// The most points a [LiveBar.segmented] bar takes. Android draws only the
  /// first ones.
  static const maxPoints = 4;
}

final class LiveBarDeterminate extends LiveBar {
  LiveBarDeterminate({required this.position, required this.max}) {
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'Must be greater than 0');
    }
    RangeError.checkValueInInterval(position, 0, max, 'position');
  }

  final int position;
  final int max;
}

final class LiveBarSegmented extends LiveBar {
  LiveBarSegmented({
    required this.position,
    required List<LiveSegment> segments,
    List<LivePoint> points = const [],
    this.tracker,
    this.start,
    this.end,
  }) : segments = List.unmodifiable(segments),
       points = List.unmodifiable(points) {
    if (segments.isEmpty) {
      throw ArgumentError.value(segments, 'segments', 'Must not be empty');
    }
    if (segments.length > LiveBar.maxSegments) {
      throw ArgumentError.value(
        segments.length,
        'segments',
        'A Live Update shows at most ${LiveBar.maxSegments} segments',
      );
    }
    if (points.length > LiveBar.maxPoints) {
      throw ArgumentError.value(
        points.length,
        'points',
        'A Live Update shows at most ${LiveBar.maxPoints} points',
      );
    }
    for (final segment in segments) {
      if (segment.length <= 0) {
        throw ArgumentError.value(
          segment.length,
          'segments',
          'Every segment must be longer than 0',
        );
      }
    }
    final total = this.total;
    RangeError.checkValueInInterval(position, 0, total, 'position');
    for (final point in points) {
      RangeError.checkValueInInterval(point.position, 0, total, 'points');
    }
  }

  final int position;
  final List<LiveSegment> segments;
  final List<LivePoint> points;
  final AndroidIcon? tracker;
  final AndroidIcon? start;
  final AndroidIcon? end;

  /// The sum of the segment lengths.
  int get total => segments.fold(0, (sum, segment) => sum + segment.length);
}

final class LiveBarIndeterminate extends LiveBar {
  const LiveBarIndeterminate();
}

/// A stretch of a [LiveBar.segmented] bar.
@immutable
final class LiveSegment {
  const LiveSegment(this.length, {this.color});

  final int length;
  final Color? color;
}

/// A mark on a [LiveBar.segmented] bar, at [position] from its start.
@immutable
final class LivePoint {
  const LivePoint(this.position, {this.color});

  final int position;
  final Color? color;
}

/// A button on a Live Update.
@immutable
final class LiveAction {
  /// A button that sends [LiveActionPressed] with [id].
  const LiveAction(String this.id, this.label);

  /// A button that removes the Live Update and sends
  /// `LiveEnded(reason: LiveEndReason.action)`.
  const LiveAction.end(this.label) : id = null;

  /// The id sent with [LiveActionPressed], or null for [LiveAction.end].
  final String? id;
  final String label;
}

/// Whether a Live Update can show, and whether Android promotes it.
enum LiveProgressAvailability {
  /// The app may not post notifications. Call `LiveProgress.requestPermission`.
  notificationsDenied,

  /// Notifications work, but the person turned off Live Updates for this app.
  /// A Live Update shows as a normal notification.
  promotionDisabled,

  /// A Live Update shows promoted, with its status bar chip.
  promoted,

  /// Android 15 or older. A Live Update shows as a normal notification.
  notPromotedOnThisVersion,
}

/// Something that happened to a Live Update.
@immutable
sealed class LiveProgressEvent {
  const LiveProgressEvent();
}

/// The person tapped the [LiveAction] with [id].
final class LiveActionPressed extends LiveProgressEvent {
  const LiveActionPressed(this.id);

  final String id;

  @override
  bool operator ==(Object other) =>
      other is LiveActionPressed && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'LiveActionPressed($id)';
}

/// The Live Update is gone. It is the last event of its handle.
final class LiveEnded extends LiveProgressEvent {
  const LiveEnded({required this.reason});

  final LiveEndReason reason;

  @override
  bool operator ==(Object other) =>
      other is LiveEnded && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'LiveEnded(reason: ${reason.name})';
}

/// Why a Live Update ended.
enum LiveEndReason {
  /// The person tapped a [LiveAction.end] button.
  action,

  /// The person swiped the Live Update away.
  dismissed,

  /// The app called `LiveProgressHandle.end`.
  app,
}
