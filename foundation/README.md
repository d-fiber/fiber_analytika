<h1 align="center">fiber_analytika</h1>

<p align="center">
  <strong>The tables, the DAOs and the shared values that keep the analytics of a Flutter app on the device, in an encrypted database.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_analytika"><img src="https://img.shields.io/pub/v/fiber_analytika.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_analytika/score"><img src="https://img.shields.io/pub/points/fiber_analytika" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_analytika/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_analytika/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_analytika/blob/main/foundation/example/lib/main.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_analytika/blob/main/foundation/CHANGELOG.md">Changelog</a> |
  <a href="https://github.com/d-fiber/fiber_analytika">All the fiber_analytika packages</a>
</p>

It is the part both sides of the analytics build on: [fiber_app_analytika](https://pub.dev/packages/fiber_app_analytika) writes the visits of the screens through it, and [fiber_services_analytika](https://pub.dev/packages/fiber_services_analytika) records the sessions and reads, sends and deletes everything through it. It knows rows, columns and SQL, never a widget, a captured tap or a report. An app usually depends on the two other packages, which bring this one.

## Installation

```sh
flutter pub add fiber_analytika
```

## Quick start

```dart
import 'package:fiber_analytika/fiber_analytika.dart';

Future<void> main() async {
  final daos = AnalytikaDaos();
  await daos.initialize();
  final session = daos.sessions.insert(
    number: 1,
    startedAt: DateTime.now().toUtc(),
    entrySource: EntrySource.launcher,
    buildMode: AnalytikaBuildMode.release,
    context: daos.contexts.rowOf(const AnalytikaContext(locale: 'fr-FR')),
  );
  print(daos.sessions.key(session).get()?.number); // 1
  await daos.dispose();
}
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_analytika/blob/main/foundation/example/lib/main.dart) for checkout sessions written and read back through the DAOs.


## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_analytika/blob/main/LICENSE).
