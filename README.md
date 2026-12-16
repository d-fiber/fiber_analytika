<h1 align="center">fiber_analytika</h1>

<p align="center">
  <strong>Local-first product analytics for Flutter apps, kept on the device and sent nowhere unless the app does.</strong>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://github.com/d-fiber/fiber_analytika/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://github.com/d-fiber/fiber_analytika/tree/main/app">App side</a> |
  <a href="https://github.com/d-fiber/fiber_analytika/tree/main/services">Services side</a> |
  <a href="https://github.com/d-fiber/fiber_analytika/tree/main/foundation">Foundation</a>
</p>

Sessions, screens, taps, journeys, funnels and replays, recorded on the device in an encrypted database. The package has no network code and no tracking id: what was recorded leaves the device only when your app sends it.

## Features

- **Recorded with no code.** Screens, taps, scrolls, text fields and sections are recorded once the app is wrapped, and a stable name on a widget is all a funnel needs.
- **Private by design.** What is typed in a text field is never read, and a tap is kept as a position from 0 to 1 on each axis, never in pixels.
- **Your own events.** Typed events sit next to the recorded ones, in the same sessions.
- **Reports on the device.** Indicators, funnels and journeys are read back as typed values that follow each new write.
- **One switch.** Removing the call to `Analytika.initialize()` turns the analytics off.

## Packages

| Package | pub.dev | What it does |
| --- | --- | --- |
| [`fiber_app_analytika`](https://github.com/d-fiber/fiber_analytika/tree/main/app) | [![pub package](https://img.shields.io/pub/v/fiber_app_analytika.svg)](https://pub.dev/packages/fiber_app_analytika) | The app side: screens, sections, taps, scrolls and forms recorded with no code. |
| [`fiber_services_analytika`](https://github.com/d-fiber/fiber_analytika/tree/main/services) | [![pub package](https://img.shields.io/pub/v/fiber_services_analytika.svg)](https://pub.dev/packages/fiber_services_analytika) | The services side: sessions, runs, typed events, reports, sending and deletion. |
| [`fiber_analytika`](https://github.com/d-fiber/fiber_analytika/tree/main/foundation) | [![pub package](https://img.shields.io/pub/v/fiber_analytika.svg)](https://pub.dev/packages/fiber_analytika) | The tables, DAOs and shared values both sides build on. |

## Installation

An app takes the two sides, which bring the foundation:

```sh
flutter pub add fiber_app_analytika fiber_services_analytika
```

## Quick start

```dart
Future<void> main() async {
  await Analytika.initialize(retentionDays: 30);
  runApp(
    AnalytikaRoot(
      child: MaterialApp(navigatorObservers: [AnalytikaNavigatorObserver()], home: const ShopScreen()),
    ),
  );
}
```

A widget your funnels count gets a stable name, and your own events go through `Analytika.events`:

```dart
Tracked(
  id: const AnalytikaId('pay'),
  child: FilledButton(onPressed: onPay, child: const Text('Pay')),
)

Analytika.events.track(const CartPaid(items: 3));
final indicators = Analytika.reports.indicators.value;
```

## Documentation

- [fiber_app_analytika](https://github.com/d-fiber/fiber_analytika/tree/main/app) and its [example](https://github.com/d-fiber/fiber_analytika/blob/main/app/example/lib/main.dart): a small shop whose screens, taps, sections and checkout form are recorded.
- [fiber_services_analytika](https://github.com/d-fiber/fiber_analytika/tree/main/services) and its [example](https://github.com/d-fiber/fiber_analytika/blob/main/services/example/lib/main.dart): a custom event, a funnel and the sending of the analytics of a shop.
- [fiber_analytika](https://github.com/d-fiber/fiber_analytika/tree/main/foundation) and its [example](https://github.com/d-fiber/fiber_analytika/blob/main/foundation/example/lib/main.dart): sessions written and read back through the DAOs.
- The API reference of each package on pub.dev: [app](https://pub.dev/documentation/fiber_app_analytika/latest/), [services](https://pub.dev/documentation/fiber_services_analytika/latest/), [foundation](https://pub.dev/documentation/fiber_analytika/latest/).

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_analytika/blob/main/LICENSE).
