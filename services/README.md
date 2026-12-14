# fiber_services_analytika

[![pub package](https://img.shields.io/pub/v/fiber_services_analytika.svg)](https://pub.dev/packages/fiber_services_analytika)
[![CI](https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml/badge.svg)](https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml)

Local analytics of how people use a Flutter app: launches, sessions, screens, taps and your own typed events, kept encrypted on the device and read back as typed reports.

Everything is recorded from the moment `Analytika.initialize()` runs, with no consent to ask and nothing to configure, and nothing leaves the device unless you send it: the package has no network code and no tracking id. The screens and the taps come from [fiber_app_analytika](https://pub.dev/packages/fiber_app_analytika).

## Installation

```sh
flutter pub add fiber_services_analytika
```

## Usage

```dart
Future<void> main() async {
  await Analytika.initialize(retentionDays: 30);
  runApp(const ShopApp());
}

Analytika.events.track(const CartPaid(items: 3));
final indicators = Analytika.reports.indicators.value;
```

Removing the call to `Analytika.initialize()` turns the analytics off. See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_analytika/blob/main/services/example/lib/main.dart) for a custom event, a funnel and the sending of the analytics of a shop.

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_analytika/blob/main/services/CHANGELOG.md).
