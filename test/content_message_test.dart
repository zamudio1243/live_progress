import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:live_progress/live_progress.dart';
import 'package:live_progress/src/content_message.dart';
import 'package:live_progress/src/messages.g.dart';

void main() {
  test('a segmented bar crosses with every segment, point and icon', () {
    final message = toMessage(
      LiveProgressContent(
        title: 'Ruta 8',
        text: 'Siguiente: parada 2',
        chip: const LiveChip.text('4 paradas'),
        bar: LiveBar.segmented(
          position: 1,
          segments: const [
            LiveSegment(1, color: Color(0xFF00FF00)),
            LiveSegment(2),
          ],
          points: const [
            LivePoint(1, color: Color(0xFFFF0000)),
            LivePoint(3),
          ],
          tracker: const AndroidIcon('ic_bus'),
          start: const AndroidIcon('ic_start'),
          end: const AndroidIcon('ic_end'),
        ),
        actions: const [
          LiveAction('share', 'Compartir'),
          LiveAction.end('Fin'),
        ],
      ),
    );

    expect(message.title, 'Ruta 8');
    expect(message.text, 'Siguiente: parada 2');
    expect(message.chipText, '4 paradas');
    expect(message.chipCountdownEpochMillis, isNull);
    expect(message.barKind, BarKind.progress);
    expect(message.barPosition, 1);
    expect(message.segmentLengths, [1, 2]);
    expect(message.segmentColors, [0xFF00FF00, null]);
    expect(message.pointPositions, [1, 3]);
    expect(message.pointColors, [0xFFFF0000, null]);
    expect(message.trackerIcon, 'ic_bus');
    expect(message.startIcon, 'ic_start');
    expect(message.endIcon, 'ic_end');
    expect(message.actionIds, ['share', null]);
    expect(message.actionLabels, ['Compartir', 'Fin']);
  });

  test('a determinate bar crosses as one segment of length max', () {
    final message = toMessage(
      LiveProgressContent(
        title: 'Descarga',
        bar: LiveBar.determinate(position: 30, max: 100),
      ),
    );

    expect(message.barKind, BarKind.progress);
    expect(message.barPosition, 30);
    expect(message.segmentLengths, [100]);
    expect(message.pointPositions, isEmpty);
  });

  test('an indeterminate bar crosses with no segments', () {
    final message = toMessage(
      LiveProgressContent(
        title: 'Buscando',
        bar: const LiveBar.indeterminate(),
      ),
    );

    expect(message.barKind, BarKind.indeterminate);
    expect(message.segmentLengths, isEmpty);
  });

  test('no bar crosses as none', () {
    expect(
      toMessage(LiveProgressContent(title: 'Viaje')).barKind,
      BarKind.none,
    );
  });

  test('a countdown chip crosses as epoch milliseconds', () {
    final until = DateTime.utc(2026, 12, 10, 18, 30);
    final message = toMessage(
      LiveProgressContent(title: 'Llega', chip: LiveChip.countdown(until)),
    );

    expect(message.chipCountdownEpochMillis, until.millisecondsSinceEpoch);
    expect(message.chipText, isNull);
  });
}
