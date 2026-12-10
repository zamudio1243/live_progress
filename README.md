# live_progress

Show Android 16 [Live Updates](https://developer.android.com/develop/ui/compose/notifications/live-update) from Dart. A Live Update is a promoted notification: it sits at the top of the shade, shows on the lock screen, and puts a chip in the status bar. Use it for something the user is following right now, such as a bus ride, a delivery, or a timer.

On Android 15 and older, the same call shows an ordinary ongoing notification with a progress bar. Your code does not branch on the Android version.

> **Status:** not released yet. The API below works on Android and was checked on an Android 17 emulator. The fallback on Android 15 and older has not been run on a device. iOS Live Activities come later, behind the same API.

## Why another package

[`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications) 23.0.0 added Live Update fields, and it is the right choice if your app already uses it for other notifications. `live_progress` exists for apps that want only the Live Update and want the compiler to keep it promotable.

| | `live_progress` | [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications) 23.0 | [`live_updates`](https://pub.dev/packages/live_updates) 0.7 | [`live_activities`](https://pub.dev/packages/live_activities) 2.6 | [`live_activity_kit`](https://pub.dev/packages/live_activity_kit) 1.1 |
| --- | --- | --- | --- | --- | --- |
| Promoted notification with `ProgressStyle` | Yes | Yes | Yes | No. Android uses your own `RemoteViews` layout. | Yes, but segments, points, and icons are not exposed |
| Status bar chip text and countdown | Yes | Yes | Yes | No | No |
| A notification that cannot be promoted fails to compile | Yes | No. You can set `colorized` or leave `ongoing` off, and Android drops the promotion without an error. | Partly | No | No |
| Says why a Live Update is not promoted, and opens its setting | Yes | Checks only. No settings shortcut. | Yes | No | No |
| One handle per Live Update, with action and dismiss events | Yes | No. You track notification ids. | Yes | No | iOS only |
| Fallback on Android 15 and older is documented | Yes | No | Yes | No | Yes, from Android 8 |
| Native code | Kotlin | Java | JNIgen and FFIgen, needs Flutter 3.50 | Kotlin you write per app | Kotlin |
| Maturity | Not released | Stable, verified publisher | Pre-1.0, first published December 2026 | Android support in beta | Unverified publisher |

The comparison is from each package's pub.dev page and changelog in December 2026.

## Requirements

- Flutter 3.50 or newer.
- `compileSdk` 36 or newer in `android/app/build.gradle.kts`.
- Android 7.0 (API 24) or newer on the device. Live Updates appear on Android 16 (API 36) and newer.

The plugin's manifest adds `POST_NOTIFICATIONS` and `POST_PROMOTED_NOTIFICATIONS`. You do not edit your manifest. The plugin depends on `androidx.core` 1.17, which needs `compileSdk` 36.

## Tutorial: follow a bus ride

You will show a Live Update for a bus ride with five stops. The status bar chip counts the stops left. The bar moves a bus icon from stop to stop. The person can end the ride from the notification.

### 1. Install the package

```sh
flutter pub add live_progress
```

### 2. Add the icons

Live Updates use Android drawables, not Flutter assets. Put a white, transparent-background vector in `android/app/src/main/res/drawable/` for each icon:

- `ic_stat_bus.xml`. The small icon. It shows in the status bar chip.
- `ic_bus.xml`. The tracker that moves along the bar.

### 3. Configure the channel once

Call `configure` before the first Live Update, for example in `main`:

```dart
import 'package:live_progress/live_progress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiveProgress.configure(
    channelName: 'Viaje en curso',
    smallIcon: const AndroidIcon('ic_stat_bus'),
  );
  runApp(const App());
}
```

`channelName` is the name people see in the app's notification settings. The channel always has the importance that Live Updates need, so you cannot pick one that blocks promotion.

### 4. Check that a Live Update can show

```dart
Future<bool> ensureLiveProgress() async {
  switch (await LiveProgress.availability()) {
    case LiveProgressAvailability.notificationsDenied:
      return LiveProgress.requestPermission();
    case LiveProgressAvailability.promotionDisabled:
      // Notifications work, but the person turned off Live Updates for this app.
      // The ride still shows as a normal notification.
      return true;
    case LiveProgressAvailability.promoted:
    case LiveProgressAvailability.notPromotedOnThisVersion:
      return true;
  }
}
```

`notPromotedOnThisVersion` means Android 15 or older. The ride shows as a normal notification.

To send the person to the switch that turns Live Updates back on, call `LiveProgress.openPromotionSettings()`. On a device without that screen, it opens the app's notification settings.

### 5. Start the Live Update

Describe what the notification shows with a `LiveProgressContent`, and pass it to `LiveProgress.start`:

```dart
LiveProgressContent rideAt(int stop) {
  const stops = 5;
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

final ride = await LiveProgress.start(rideAt(0));
```

On Android 16, the notification moves to the top of the shade, and the status bar shows the bus icon with **5 paradas**. Android hides the chip while your app is on screen, so go to the home screen to see it.

### 6. Update it as the bus moves

```dart
await ride.update(rideAt(3));
```

The tracker moves to the third point and the chip reads **2 paradas**. An update does not sound or vibrate.

### 7. Listen for the person's actions

```dart
ride.events.listen((event) {
  switch (event) {
    case LiveActionPressed(:final id):
      print('Pressed $id');
    case LiveEnded(:final reason):
      print('Ended: $reason');
  }
});
```

When the person taps **Terminar viaje**, the plugin removes the notification, then sends `LiveEnded(reason: LiveEndReason.action)`. Removal happens in Kotlin, so it works even if the Flutter engine is not running. If your own foreground service holds the notification, see [Use it with your own foreground service](#use-it-with-your-own-foreground-service).

When the person swipes the Live Update away, you get `LiveEnded(reason: LiveEndReason.dismissed)`. Later calls to `ride.update` do nothing, because Android asks apps not to bring back a dismissed Live Update.

A `LiveAction(id, label)` tap reaches Dart only while the Flutter engine runs. With no engine, the tap is dropped.

### 8. End it

```dart
await ride.end();
```

`end` sends `LiveEnded(reason: LiveEndReason.app)`. Every handle's `events` ends with exactly one `LiveEnded`, then closes.

To leave a final state on screen for a moment, pass it with a delay:

```dart
await ride.end(
  last: rideAt(5),
  dismissAfter: const Duration(seconds: 10),
);
```

Without `dismissAfter`, `last` stays as an ordinary notification until the person swipes it away. Without `last`, `dismissAfter` does nothing.

## What the person sees

| Content | Android 16 and newer | Android 15 and older |
| --- | --- | --- |
| `title`, `text` | Title and text | Title and text |
| `bar` | `ProgressStyle` bar with segments, points, and tracker | Plain progress bar from 0 to the sum of the segment lengths |
| `LiveChip.text` | Status bar chip. On a Pixel 9a emulator with API 37, "21 paradas" (10 characters) showed in full. Longer text is cut to fit 96 dp. | Sub text in the notification header |
| `LiveChip.countdown` | Status bar chip that counts down to the time | Countdown timer in the notification header |
| `actions` | Up to 3 buttons | Up to 3 buttons |
| Tap on the notification | Opens the app | Opens the app |

The person can turn off Live Updates for your app at any time. The notification then shows as a normal one, and `availability()` returns `promotionDisabled`.

## API

### `LiveProgress`

| Member | Does |
| --- | --- |
| `configure({required String channelName, required AndroidIcon smallIcon})` | Creates the notification channel. Call it again to rename the channel. |
| `availability()` | Returns a `LiveProgressAvailability`. |
| `requestPermission()` | Asks for `POST_NOTIFICATIONS` on Android 13 and newer. Returns whether it was granted. |
| `openPromotionSettings()` | Opens the screen where the person turns Live Updates on for the app. |
| `start(LiveProgressContent content)` | Shows a Live Update and returns its `LiveProgressHandle`. |
| `active()` | Returns the handles of Live Updates still on screen, for example after the app restarts. A Live Update that ended but still shows its `last` content is not included. |

### `LiveProgressHandle`

| Member | Does |
| --- | --- |
| `update(LiveProgressContent content)` | Replaces what the notification shows. Does nothing after the Live Update ends. |
| `end({LiveProgressContent? last, Duration? dismissAfter})` | Removes the notification, or shows `last` and removes it after `dismissAfter`. |
| `events` | A broadcast `Stream<LiveProgressEvent>` of `LiveActionPressed`, then one `LiveEnded`. |
| `id` | The Android notification id. Ids grow from one `start` to the next, for example 1, then 3, so if your app posts its own notifications with fixed ids, give them a tag or keep them in another range. |

`LiveEnded.reason` is a `LiveEndReason`: `action` when the person tapped a `LiveAction.end` button, `dismissed` when they swiped it away, and `app` when the app called `end`.

### `LiveProgressContent`

| Field | Type | Notes |
| --- | --- | --- |
| `title` | `String` | Required. Android does not promote a notification without a title. |
| `text` | `String?` | |
| `chip` | `LiveChip?` | `LiveChip.text(String)` or `LiveChip.countdown(DateTime)`. Without a chip, the status bar shows only the small icon. |
| `bar` | `LiveBar?` | `LiveBar.determinate(position:, max:)`, `LiveBar.segmented(position:, segments:, points:, tracker:, start:, end:)`, or `LiveBar.indeterminate()`. `LiveBar.segmented` takes up to 10 segments (`LiveBar.maxSegments`) and up to 4 points (`LiveBar.maxPoints`). |
| `actions` | `List<LiveAction>` | Up to 3. `LiveAction(id, label)` sends `LiveActionPressed`. `LiveAction.end(label)` ends the Live Update. |

`LiveBar.segmented` throws an `ArgumentError` when `position` or a point lies outside the total length of the segments, when there are no segments or more than 10, when a segment is not longer than 0, or when there are more than 4 points. Android would merge the extra segments into one and drop the extra points without an error. `LiveBar.determinate` throws one unless `0 < max` and `0 <= position <= max`. `LiveProgressContent` throws one for more than 3 actions. `LiveSegment` and `LivePoint` take an optional `Color`.

## Use it with your own foreground service

If your app already runs a foreground service, the service needs a notification for `startForeground`. Start the Live Update from Dart first, then pass its notification to the service in Kotlin:

```kotlin
val notification = LiveProgressNotifications.current(context, id)
ServiceCompat.startForeground(this, id, notification, type)
```

`id` is `LiveProgressHandle.id`, which you send to Kotlin through your own channel. Later updates from Dart replace the same notification, so the service keeps it. `current` throws an `IllegalArgumentException` when no Live Update has that id.

While the service holds the notification, Android ignores `NotificationManager.cancel()` for it. A tap on a `LiveAction.end` button then leaves the Live Update on screen until the service stops. Your Dart code can stop the service when it gets `LiveEnded`, but only while the Flutter engine runs. To stop it without Dart, listen in the service:

```kotlin
override fun onCreate() {
    super.onCreate()
    LiveProgressNotifications.setOnEnded { stopSelf() }
}

override fun onDestroy() {
    LiveProgressNotifications.setOnEnded(null)
    super.onDestroy()
}
```

The listener gets the id of each Live Update that the person ends with a `LiveAction.end` button or by swiping it away. If your app runs more than one Live Update, compare that id with the one the service holds. The listener does not run when the app calls `LiveProgressHandle.end`. It runs on the main thread, and only one listener is set at a time.

## License

MIT
