## 2.1.0

* Requires `fiber_analytika` 3.0.0 and `fiber_observable` 4.0.0 or later, their latest versions. Tested with `fiber_database` 3.0.0, its latest version.

## 2.0.2

* Requires `fiber_analytika` 2.1.2 or later, its latest version, which reads a damaged JSON column as empty instead of throwing.

## 2.0.1

* Requires `fiber_analytika` 2.1.1 and `fiber_database` 2.0.1 or later, their latest versions.

## 2.0.0

### Breaking changes

* Personal data is redacted by default. An email address, a phone number or a long token found in a screen name, a tap or field label, a section name or a screen parameter is now recorded as `<redacted>` or left out, and the query and the fragment of a route name are dropped, so the names recorded for the same screens and taps can differ from those of 1.x.

To keep recording them as before:

```dart
AnalytikaApp.isRedactingPersonalData = false;
```

Migration: set it once before `runApp` if a report, a dashboard or a test matches on a name that holds such a value; otherwise nothing changes. Names without personal data are recorded as before.

### Changes

* The names of the screens, the labels of the taps and fields and the names of the sections are read after decoding their percent encodings, and an email address, a phone number or a long token in them is recorded as `<redacted>`; the query and the fragment of a route name are dropped. A parameter of a screen holding one is left out, where only a raw `@` was before. `AnalytikaApp.isRedactingPersonalData`, `true` by default, turns it off.
* A dialog that replaces a screen no longer starts a visit of its own: the screen below comes back on top under the dialog. A screen that replaces a dialog starts a visit, arrived by `ScreenArrival.replace`, instead of being missed.
* Requires `fiber_analytika` 2.1.0 and `fiber_observable` 3.0.4 or later, their latest versions. Tested with `fiber_database` 2.0.0, its latest version, which its tests now require.

## 1.1.3

* Requires `fiber_analytika` 2.0.0 or later, its latest version.

## 1.1.2

* Requires `fiber_analytika` 1.1.0, `fiber_database` 1.2.2 and `fiber_observable` 3.0.3 or later, their latest versions. The uses of the features the app counts are also kept by session, and deleted with it.

## 1.1.1

* Requires `fiber_analytika` 1.0.6, `fiber_database` 1.2.1 and `fiber_observable` 3.0.1 or later, their latest versions.

## 1.1.0

* Requires `fiber_observable` 3.0.0 and `fiber_database` 1.2.0 or later, their latest versions.

## 1.0.4

* Requires `fiber_analytika` 1.0.5 and `fiber_database` 1.1.3 or later, their latest versions.

## 1.0.3

* Requires `fiber_analytika` 1.0.4, `fiber_database` 1.1.2 and `fiber_observable` 2.1.0 or later, their latest versions.

## 1.0.2

* Requires `fiber_observable` 2.0.0, where the read-only view of an observable is `observable()`, and `fiber_database` 1.1.0 for its tests, their latest versions.

## 1.0.1

* Requires `fiber_analytika` 1.0.1, `fiber_observable` 1.0.1, `clock` 1.1.3, `material_ui` 1.14.0 and `meta` 1.19.0 or later, their latest versions.

## 1.0.0

* Adds `AnalytikaApp`, which records everything it can on every screen with no configuration, with `start`, `stop`, `isRunning` and `describer`.
* Records taps, long presses, double taps, dead taps and bursts of rage taps, with their position relative to the view and the name of the widget hit.
* Records the time each text field keeps the focus, never what is typed in it.
* Records the visits of the screens a navigator shows, with `AnalytikaNavigatorObserver`, and the dialogs and sheets over them.
* Names the screens by their location, or by what `AnalytikaApp.describer`, a `ScreenDescriber`, returns as a `ScreenDescription`, whose parameters are the only ones recorded.
* Records route arguments only when they implement `TrackedArguments`.
* Adds `AnalytikaRoot`, which follows the sections seen, the depth of each scrollable, the keyboard, the snack bars and the errors under text fields of the screen on top.
* Adds `Tracked` to give a widget a stable `AnalytikaId`, `AnalytikaName` to name a section, and `AnalytikaIgnore` to leave a subtree out of what is recorded.
* Adds `TrackedForm`, which records when a form starts, is submitted with `TrackedForm.submitted`, or is abandoned, with the last field used.
* Adds `TrackedTabs`, which records each change of a `TabController`.
* Counts the frames drawn during each visit, and the janky ones.
* Writes the visits into the sessions of `fiber_services_analytika` once `Analytika.initialize()` ran, keeps up to 500 interactions made before, and writes nothing and never fails when it never runs.
* Adds `addFrameTimingsForTest` in `package:fiber_app_analytika/testing.dart` to count frames in a widget test.
