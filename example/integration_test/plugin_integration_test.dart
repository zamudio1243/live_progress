import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:live_progress/live_progress.dart';

LiveProgressContent content(int position) => LiveProgressContent(
  title: 'Prueba',
  chip: LiveChip.text('$position'),
  bar: LiveBar.determinate(position: position, max: 3),
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('starts, updates and ends a Live Update', (tester) async {
    await LiveProgress.configure(
      channelName: 'Pruebas',
      smallIcon: const AndroidIcon('ic_stat_bus'),
    );

    final handle = await LiveProgress.start(content(0));
    expect([for (final h in await LiveProgress.active()) h.id], [handle.id]);

    await handle.update(content(2));
    expect([for (final h in await LiveProgress.active()) h.id], [handle.id]);

    final ended = handle.events.first;
    await handle.end();
    expect(await ended, const LiveEnded(reason: LiveEndReason.app));
    expect(await LiveProgress.active(), isEmpty);
  });
}
