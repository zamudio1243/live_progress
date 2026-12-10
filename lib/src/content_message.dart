import 'messages.g.dart';
import 'models.dart';

/// Flattens [content] into the message that crosses to Kotlin.
ContentMessage toMessage(LiveProgressContent content) {
  final chip = content.chip;
  final progress = switch (content.bar) {
    LiveBarDeterminate(:final position, :final max) => LiveBarSegmented(
      position: position,
      segments: [LiveSegment(max)],
    ),
    final LiveBarSegmented bar => bar,
    LiveBarIndeterminate() || null => null,
  };
  final segments = progress?.segments ?? const <LiveSegment>[];
  final points = progress?.points ?? const <LivePoint>[];
  return ContentMessage(
    title: content.title,
    text: content.text,
    chipText: chip is LiveChipText ? chip.text : null,
    chipCountdownEpochMillis: chip is LiveChipCountdown
        ? chip.until.millisecondsSinceEpoch
        : null,
    barKind: switch (content.bar) {
      null => BarKind.none,
      LiveBarIndeterminate() => BarKind.indeterminate,
      LiveBarDeterminate() || LiveBarSegmented() => BarKind.progress,
    },
    barPosition: progress?.position ?? 0,
    segmentLengths: [for (final s in segments) s.length],
    segmentColors: [for (final s in segments) s.color?.toARGB32()],
    pointPositions: [for (final p in points) p.position],
    pointColors: [for (final p in points) p.color?.toARGB32()],
    trackerIcon: progress?.tracker?.name,
    startIcon: progress?.start?.name,
    endIcon: progress?.end?.name,
    actionIds: [for (final a in content.actions) a.id],
    actionLabels: [for (final a in content.actions) a.label],
  );
}
