import 'package:flutter_test/flutter_test.dart';
import 'package:live_progress/live_progress.dart';

void main() {
  group('LiveBar.segmented', () {
    LiveBar segmented({int position = 0, List<LivePoint> points = const []}) =>
        LiveBar.segmented(
          position: position,
          segments: const [LiveSegment(2), LiveSegment(3)],
          points: points,
        );

    test('accepts a position and points from 0 to the total length', () {
      expect(
        () =>
            segmented(position: 5, points: const [LivePoint(0), LivePoint(5)]),
        returnsNormally,
      );
    });

    test('rejects a position past the total length', () {
      expect(() => segmented(position: 6), throwsArgumentError);
    });

    test('rejects a negative position', () {
      expect(() => segmented(position: -1), throwsArgumentError);
    });

    test('rejects a point past the total length', () {
      expect(
        () => segmented(points: const [LivePoint(6)]),
        throwsArgumentError,
      );
    });

    test('rejects no segments', () {
      expect(
        () => LiveBar.segmented(position: 0, segments: const []),
        throwsArgumentError,
      );
    });

    test('accepts 10 segments', () {
      expect(
        () => LiveBar.segmented(
          position: 0,
          segments: List.filled(10, const LiveSegment(1)),
        ),
        returnsNormally,
      );
    });

    test('rejects an eleventh segment', () {
      expect(
        () => LiveBar.segmented(
          position: 0,
          segments: List.filled(11, const LiveSegment(1)),
        ),
        throwsArgumentError,
      );
    });

    test('accepts 4 points', () {
      expect(
        () => segmented(points: [for (var i = 1; i <= 4; i++) LivePoint(i)]),
        returnsNormally,
      );
    });

    test('rejects a fifth point', () {
      expect(
        () => segmented(points: [for (var i = 1; i <= 5; i++) LivePoint(i)]),
        throwsArgumentError,
      );
    });

    test('rejects a segment of length 0', () {
      expect(
        () => LiveBar.segmented(position: 0, segments: const [LiveSegment(0)]),
        throwsArgumentError,
      );
    });
  });

  group('LiveBar.determinate', () {
    test('accepts a position up to max', () {
      expect(() => LiveBar.determinate(position: 10, max: 10), returnsNormally);
    });

    test('rejects a position past max', () {
      expect(
        () => LiveBar.determinate(position: 11, max: 10),
        throwsArgumentError,
      );
    });

    test('rejects a max of 0', () {
      expect(
        () => LiveBar.determinate(position: 0, max: 0),
        throwsArgumentError,
      );
    });
  });

  group('LiveProgressContent', () {
    test('accepts 3 actions', () {
      expect(
        () => LiveProgressContent(
          title: 'Ride',
          actions: const [
            LiveAction('a', 'A'),
            LiveAction('b', 'B'),
            LiveAction.end('End'),
          ],
        ),
        returnsNormally,
      );
    });

    test('rejects a fourth action', () {
      expect(
        () => LiveProgressContent(
          title: 'Ride',
          actions: const [
            LiveAction('a', 'A'),
            LiveAction('b', 'B'),
            LiveAction('c', 'C'),
            LiveAction.end('End'),
          ],
        ),
        throwsArgumentError,
      );
    });
  });
}
