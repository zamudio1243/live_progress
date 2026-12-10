import 'package:live_progress/live_progress.dart';
import 'package:material_ui/material_ui.dart';

const stops = 5;

LiveProgressContent rideAt(int stop) {
  return LiveProgressContent(
    title: 'Ruta 8 hacia Centro',
    text: stop < stops ? 'Siguiente: parada ${stop + 1}' : 'Llegaste',
    chip: LiveChip.text('${stops - stop} paradas'),
    bar: LiveBar.segmented(
      position: stop,
      segments: [for (var i = 0; i < stops; i++) const LiveSegment(1)],
      points: [for (var i = 1; i < stops; i++) LivePoint(i)],
      tracker: const AndroidIcon('ic_bus'),
    ),
    actions: const [LiveAction.end('Terminar viaje')],
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiveProgress.configure(
    channelName: 'Viaje en curso',
    smallIcon: const AndroidIcon('ic_stat_bus'),
  );
  runApp(const MaterialApp(home: RideScreen()));
}

class RideScreen extends StatefulWidget {
  const RideScreen({super.key});

  @override
  State<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends State<RideScreen> with WidgetsBindingObserver {
  LiveProgressAvailability? _availability;
  LiveProgressHandle? _ride;
  var _stop = 0;
  final _log = <String>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshAvailability();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshAvailability();
  }

  Future<void> _refreshAvailability() async {
    final availability = await LiveProgress.availability();
    if (mounted) setState(() => _availability = availability);
  }

  void _record(String line) => setState(() => _log.insert(0, line));

  Future<void> _start() async {
    if (_availability == LiveProgressAvailability.notificationsDenied &&
        !await LiveProgress.requestPermission()) {
      _record('Sin permiso de notificaciones');
      return;
    }
    await _refreshAvailability();
    final ride = await LiveProgress.start(rideAt(0));
    ride.events.listen((event) {
      _record('$event');
      if (event is LiveEnded) setState(() => _ride = null);
    });
    setState(() {
      _ride = ride;
      _stop = 0;
    });
    _record('Inicio, id ${ride.id}');
  }

  Future<void> _nextStop() async {
    final ride = _ride;
    if (ride == null || _stop == stops) return;
    setState(() => _stop++);
    await ride.update(rideAt(_stop));
    _record('Parada $_stop');
  }

  @override
  Widget build(BuildContext context) {
    final ride = _ride;
    return Scaffold(
      appBar: AppBar(title: const Text('live_progress')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Disponibilidad: ${_availability?.name ?? '...'}'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: ride == null ? _start : null,
            child: const Text('Iniciar viaje'),
          ),
          FilledButton.tonal(
            onPressed: ride != null && _stop < stops ? _nextStop : null,
            child: const Text('Siguiente parada'),
          ),
          OutlinedButton(onPressed: ride?.end, child: const Text('Terminar')),
          TextButton(
            onPressed: LiveProgress.openPromotionSettings,
            child: const Text('Abrir ajustes de Live Updates'),
          ),
          const Divider(),
          for (final line in _log) Text(line),
        ],
      ),
    );
  }
}
