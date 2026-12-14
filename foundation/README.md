# fiber_analytika

[![pub package](https://img.shields.io/pub/v/fiber_analytika.svg)](https://pub.dev/packages/fiber_analytika)
[![CI](https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml/badge.svg)](https://github.com/d-fiber/fiber_analytika/actions/workflows/ci.yml)

The tables, the DAOs and the shared values that keep the analytics of a Flutter app on the device, in an encrypted database.

It is the part both sides of the analytics build on: [fiber_app_analytika](https://pub.dev/packages/fiber_app_analytika) writes the visits of the screens through it, and [fiber_services_analytika](https://pub.dev/packages/fiber_services_analytika) records the sessions and reads, sends and deletes everything through it. It knows rows, columns and SQL, never a widget, a captured tap or a report. An app usually depends on the two other packages, which bring this one.

## Installation

```sh
flutter pub add fiber_analytika
```

## Usage

```dart
import 'package:fiber_analytika/fiber_analytika.dart';

Future<void> main() async {
  final daos = await AnalytikaDaos.open();
  final session = daos.sessions.insert(
    number: 1,
    startedAt: DateTime.now().toUtc(),
    entrySource: EntrySource.launcher,
    buildMode: AnalytikaBuildMode.release,
    context: daos.contexts.rowOf(const AnalytikaContext(locale: 'fr-FR')),
  );
  print(daos.sessions.find(session)?.number); // 1
  daos.close();
}
```

See [`example/lib/main.dart`](https://github.com/d-fiber/fiber_analytika/blob/main/foundation/example/lib/main.dart) for checkout sessions written and read back through the DAOs.

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_analytika/blob/main/foundation/CHANGELOG.md).
