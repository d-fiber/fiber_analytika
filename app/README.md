# fiber_app_analytika

[![pub package](https://img.shields.io/pub/v/fiber_app_analytika.svg)](https://pub.dev/packages/fiber_app_analytika)
[![CI](https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml/badge.svg)](https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml)

The analytics of the app side: the screens, taps, scrolls, text fields and sections a user goes through, written as visits into the sessions of the services.

It only writes: reading, sending and deleting what was recorded is the job of [fiber_services_analytika](https://pub.dev/packages/fiber_services_analytika). Nothing is written until `Analytika.initialize()` runs, what is typed in a text field is never read, and a tap is kept as a position from 0 to 1 on each axis, never in pixels.

## Installation

```sh
flutter pub add fiber_app_analytika
```

## Usage

Wrap the app in an `AnalytikaRoot` and give its navigator an `AnalytikaNavigatorObserver`: everything else is recorded with no code.

```dart
runApp(
  AnalytikaRoot(
    child: MaterialApp(navigatorObservers: [AnalytikaNavigatorObserver()], home: const ShopScreen()),
  ),
);
```

What you add is a stable name on the widgets your funnels and indicators count:

```dart
Tracked(
  id: const AnalytikaId('pay'),
  child: FilledButton(onPressed: onPay, child: const Text('Pay')),
)
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_analytika/blob/main/app/example/lib/main.dart) for a small shop whose screens, taps, sections and checkout form are recorded.

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_analytika/blob/main/app/CHANGELOG.md).
