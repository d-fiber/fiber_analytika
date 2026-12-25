<h1 align="center">fiber_services_analytika</h1>

<p align="center">
  <strong>Local analytics of how people use a Flutter app: launches, sessions, screens, taps and your own typed events, kept encrypted on the device and read back as typed reports.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_services_analytika"><img src="https://img.shields.io/pub/v/fiber_services_analytika.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_services_analytika/score"><img src="https://img.shields.io/pub/points/fiber_services_analytika" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_analytika/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_services_analytika/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_analytika/blob/main/services/example/lib/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_analytika/blob/main/services/CHANGELOG.md">Changelog</a> |
  <a href="https://github.com/d-fiber/fiber_analytika">All the fiber_analytika packages</a>
</p>

Everything is recorded from the moment `Analytika.initialize()` runs, with no consent to ask and nothing to configure, and nothing leaves the device unless you send it: the package has no network code and no tracking id. The screens and the taps come from [fiber_app_analytika](https://pub.dev/packages/fiber_app_analytika).

## Installation

```sh
flutter pub add fiber_services_analytika
```

## Quick start

```dart
Future<void> main() async {
  await Analytika.initialize();
  runApp(const ShopApp());
}

final indicators = Analytika.reports.indicators.value;
```

A service declares its own events in a typed group, whose code the build of [fiber_services](https://pub.dev/packages/fiber_services) writes, and reads how often they were sent:

```dart
@Analytics(tag: 'cart')
abstract final class CartAnalytics {
  @Track()
  void paid({required int items});
}

analytika.cart.paid(items: 3);         // recorded as cart_paid
analytika.cart.paid.count;             // Observable<int>
```

A field is a number, a bool, an enum or a `@Json` model of them: never a `String`, so nothing the user typed and no id is recorded.

The analytics are kept 30 days: at each launch, then once a day, everything dated older than that is deleted on their own, the sessions with their screens, taps, events and uses of the features, the runs and the days of use. Only the first launch, the first version, the count of sessions and the retention milestones outlive it. `retentionDays` may shorten that, never lengthen it. A row dated more than a day after the time of the purge, written while the clock of the device was ahead, is deleted with them. Removing the call to `Analytika.initialize()` turns the analytics off. See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_analytika/blob/main/services/example/lib/main.dart) for a custom event, a funnel and the sending of the analytics of a shop.


## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_analytika/blob/main/LICENSE).
