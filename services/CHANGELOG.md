## 6.1.0

* `Analytika.defaultDevice` is public: the code that starts the analytics, such as `fiber_services`, sets the device that `Analytika.initialize()` reads when it is given none.

## 6.0.0

### Breaking changes

* The books name their selections after what they take, as the other Fiber packages do. Migration: replace each call by the line of its row below.

  | Removed | Replacement |
  | --- | --- |
  | `Analytika.events.named(name)` | `Analytika.events.name(name)` |
  | `Analytika.events.ofSession(session)` | `Analytika.events.session(session)` |
  | `Analytika.interactions.ofSession(session)` | `Analytika.interactions.session(session)` |
  | `Analytika.runs.byId(id)` | `Analytika.runs.key(id)` |
  | `Analytika.screens.of(screen)` | `Analytika.screens.key(screen)` |
  | `Analytika.sessions.byId(id)` | `Analytika.sessions.key(id)` |
  | `Analytika.sessions.clear()` | `Analytika.sessions.all.delete()` |
  | `Analytika.sessions.clearBefore(cutoff)` | `Analytika.sessions.before(cutoff).delete()` |
  | `AnalytikaTrack.send(sent, fields:)` | `send(sent: sent, fields:)` |
  | `AnalytikaMemoryReading(totalBytes:)` | `AnalytikaMemoryReading(totalBytes)` |
  | `AnalytikaRegionReading(timeZoneId:)` | `AnalytikaRegionReading(timeZoneId)` |
  | extension `AnalytikaTrackTesting` | `AnalytikaTrackTestingExtension` |

* `Analytika.sessions.all` and `Analytika.sessions.before(cutoff)` give a `SessionSelection`, a read of the sessions whose `delete()` deletes them but the current one.
* The analytics no longer write to the console: an event dropped because its fields hold themselves is reported as a `DroppedEvent`, a retention cut down to `AnalytikaOptions.maxRetentionDays` as a `CappedRetention`, and a failed write as a `WriteFailure`, all to `AnalytikaIssues.stream`. Migration: listen to `AnalytikaIssues.stream` to keep seeing them.

### Changes

* Requires `fiber_analytika` 3.0.0, `fiber_database` 3.1.0, `fiber_observable` 4.0.0 and `fiber_parity` 3.0.0 or later, their latest versions.

## 5.0.0

### Breaking changes

* A NaN or infinite number sent in the fields of an event, at any depth, is recorded as `null` instead of the text `NaN`, `Infinity` or `-Infinity`, which changed the type of the value read back. Migration: none, unless a reader matched those texts; it now reads `null`.
* The fields of a `RecordedEvent` read back, and the lists and objects in them, are unmodifiable: changing them throws an `UnsupportedError` instead of changing a value the reads compare. Migration: copy the map before changing it, `{...event.fields}`.
* `Analytika.share.toJson`, `writeFile` and `send` export only the runs of the sessions their query takes, with their timelines, instead of every run kept, so that sending the sessions since the last send repeats no device data. The indicators, the usage, the adoption and the heatmaps stay counts over every session kept. Migration: a server that read the runs of earlier sessions from each export keeps the runs it received before.
* A funnel with a `within` window starts again from the latest first step when the next step comes after the window, so a checkout started again and paid within the window converts; a session reports the steps of its furthest attempt. The conversion of funnels with retries goes up. Migration: none.
* Refused inputs, each with an `AnalytikaException`:
  * an event name that is blank, as an empty one already was, with `AnalytikaErrorCode.emptyEventName`;
  * an event name longer than `AnalytikaTrack.maxNameLength` (128 characters), or fields that take more than `AnalytikaTrack.maxFieldsBytes` (8 KiB) of JSON, with the new `AnalytikaErrorCode.eventTooLarge`;
  * a `Funnel` whose `within` is zero or negative, at the read of its report, with `AnalytikaErrorCode.invalidQuery`.

  Migration: give a name with a letter, keep the fields of one event small, and give a window above zero. A `switch` over `AnalytikaErrorCode` gets the new case `eventTooLarge`.

### Changes

* `Analytika.interactions.searched` with a negative length or count, and `tabChanged` with a negative index, are not recorded, as no search or tab has them.
* The fields of an event are copied when it is sent, before `Analytika.initialize()` as after it: a map changed after the send leaves the event as it was sent.
* An event whose fields column is not JSON reads with empty fields, so it no longer stops the export (`fiber_analytika` 2.1.2).
* Requires `fiber_analytika` 2.1.2 or later, its latest version.

## 4.0.0

* Breaking: `AnalytikaSender` is the type of a function, `Future<void> Function(String export)`, instead of an interface with one `send` method: give `Analytika.initialize(sender:)` a function, or the `send` of the class that holds the client of the app (`sender: HttpAnalytikaSender().send`).
* `Analytika.initialize()` called while `Analytika.dispose()` runs, awaited or not, starts once the dispose completed: the analytics end initialized, and the screens of the app recorded, instead of disposed or with the app side cut off.
* The purge of the retention also deletes the sessions and runs dated more than a day after its time, written while the clock of the device was ahead, so that none outlives the retention.
* One reading of the clock far in the future no longer shifts the times written after it, nor makes the daily purge delete the sessions kept: the times follow the clock again once it moved back by more than a day.
* Requires `fiber_analytika` 2.1.1, `fiber_database` 2.0.1, `fiber_observable` 3.0.4, `fiber_parity` 2.0.0 and `sqlite3` 3.9.4 or later, their latest versions. With `fiber_parity` 2, the values compare with its stricter equality: a map keyed by NaN compares its values, a set or a map with an equality of its own is compared by its contents, and an `int` equals a `double` only when the `double` holds exactly that `int`.

## 3.0.1

* Requires `fiber_analytika` 2.0.0 or later, its latest version, which drops the tables of the first times of the events and of the totals of the features: after it, only the first launch, the first version, the count of sessions and the retention milestones outlive the retention.

## 3.0.0

* At each launch, then once a day, the purge of the retention deletes everything dated older than `retentionDays` (30 days by default and at most): the sessions with their screens, interactions, events and uses of the features, the runs, and the days of use before the cutoff. Only the first launch, the first version, the count of sessions and the retention milestones outlive it.
* Breaking: `Analytika.reports.adoption` covers the sessions kept: `uses`, `sessions`, `firstUsedAt` and `lastUsedAt` no longer count the sessions the retention or `Analytika.sessions.clear()` deleted, and `share` is out of the sessions kept instead of every session since the first launch.
* Breaking: `Analytika.reports.timeToFirst` and `AnalytikaTrack.timeToFirst` are known while the first session is kept: they give `null` once the retention or a clearing deleted it.
* Breaking: `RetentionReport.longestStreak` covers the days the retention keeps. The first use, the day number and the milestones still cover the whole life of the app.
* Requires `fiber_analytika` 1.1.0, `fiber_database` 1.2.2 and `fiber_observable` 3.0.3 or later, their latest versions.

## 2.0.0

* Adds the typed events of the services: `@Analytics(tag:, name:)` declares a group of events in the file of a service, and `@Track()` each event, named after the tag and the method in snake_case (`payment_succeeded`). The build of `fiber_services` writes the code: the service sends `analytika.payment.succeeded(amountCents: 1200)`.
* Adds `AnalytikaGroups`, which `AnalytikaWriter` implements, `AnalytikaTrack` and its reads `count`, `countSince`, `lastAt` and `timeToFirst`, `AnalytikaSent`, `AnalytikaWriter.funnel` (an `AnalytikaFunnel` with its `rate`) and `AnalytikaWriter.session` (`current` and `count`, the sessions started since the first launch).
* Adds, in `testing.dart`, `sent` on each event, the values it was sent with, kept in memory by `startAnalytikaForTest` and `captureTracksForTest`, with or without `Analytika.initialize()`.
* Exports `ParityProps`, which the generated `AnalytikaSent` classes write.
* Breaking: removes `AnalytikaEvent`, `EventBook.track` and `AnalytikaWriter.track`. Declare a `@Track` in the `@Analytics` group of the service instead.
* Nothing changes on disk, nor for the app: the events are written in the same table, and the reads, the reports and the export of `Analytika` read them as before.

## 1.2.0

* The analytics are kept 30 days at most: `AnalytikaOptions.maxRetentionDays` is 30, and `AnalytikaOptions.defaultRetentionDays` is now 30 instead of 90, so a `retentionDays` left out keeps the sessions for 30 days instead of 90.
* A `retentionDays` above 30 is cut down to 30: `Analytika.initialize()` still starts, keeps the sessions for 30 days and logs a warning. `AnalytikaOptions.retainedDays` and `AnalytikaOptions.retention` give the time the sessions are really kept, and `AnalytikaOptions.isRetentionCapped` whether `retentionDays` was cut down.
* The old sessions are also deleted while the app runs: a session that starts a day or more after the last deletion deletes the sessions older than the retention, not only `Analytika.initialize()`.

## 1.1.1

* Requires `fiber_analytika` 1.0.6, `fiber_database` 1.2.1 and `fiber_observable` 3.0.1 or later, their latest versions.

## 1.1.0

* Requires `fiber_observable` 3.0.0 and `fiber_database` 1.2.0 or later, their latest versions.

## 1.0.4

* Requires `fiber_analytika` 1.0.5 and `fiber_database` 1.1.3 or later, their latest versions.

## 1.0.3

* Requires `fiber_analytika` 1.0.4, `fiber_database` 1.1.2, `fiber_observable` 2.1.0 and `path_provider` 2.1.7 or later, their latest versions.

## 1.0.2

* Requires `fiber_observable` 2.0.0, where the read-only view of an observable is `observable()`, and `fiber_database` 1.1.0 or later, their latest versions.
* The example of `BreadcrumbBook` writes to `Logan`, the name of the logs in `fiber_log` 2.0.0.

## 1.0.1

* Requires `fiber_analytika` 1.0.1, `fiber_database` 1.0.1, `fiber_observable` 1.0.1, `fiber_parity` 1.0.1, `clock` 1.1.3, `meta` 1.19.0, `path` 1.9.1 and `sqlite3` 3.9.3 or later, their latest versions.

## 1.0.0

* Adds `Analytika`, the local analytics of the app, started with `initialize` and stopped with `dispose`, with `isInitialized` to follow them. `initialize` alone starts recording, with no consent to ask; an app that never calls it records nothing.
* Keeps everything in the encrypted database of the app, and sends nothing on its own.
* Reads the device only through an `AnalytikaDeviceSource`, so the package needs no native code; `initialize` takes the device set as the default when `device` is left out, else `AnalytikaDeviceSource.none()`, which records the runs without it.
* Records each launch as a run, with its app, its device, the timeline of its changes and its `RunTotals`, read with `Analytika.runs`, and the battery consumed per hour with `RunStatistics`.
* Records the sessions, which end after `sessionTimeout` in the background, with their active time, cold start, app version, build mode and `EntrySource`, read with `Analytika.sessions`.
* Reads the visits of the screens that `fiber_app_analytika` writes into the sessions, with their counters, sections, scroll depths, overlays and frames, through `Analytika.screens`.
* Adds typed custom events, `AnalytikaEvent` and `AnalytikaEventName`, recorded with `Analytika.events.track` and read by session, name, time, `EventQuery` or page.
* Records the errors shown, retries, searches and tab changes a service reports through `Analytika.interactions`, and reads every interaction of a session.
* Adds `AnalytikaWriter`, a `const` value that records to `Analytika` and that a test replaces.
* Keeps up to `Analytika.pendingLimit` events and interactions made before `initialize`, and writes them once it completes.
* Returns every read as an `AnalytikaObservable`, with its `value` now and a `stream` that updates once per burst of writes.
* Computes the indicators, funnels, time to a first event, screen performance, journeys, next and previous screens, retention on the device, exit screens, frustration, slow screens and feature adoption, through `Analytika.reports` and `Analytika.screens`.
* Adds the breadcrumbs of the last screens and taps, the structural replay of a session and the tap heatmaps of each screen.
* Exports the analytics as JSON with `Analytika.share.toJson` and `writeFile`, and sends them with `Analytika.share.send` through the `AnalytikaSender` given to `initialize`.
* Deletes the sessions older than the `retentionDays` of `initialize` at each start, and on demand with `Analytika.sessions.clear` and `clearBefore`.
* Throws only `AnalytikaException`, whose `AnalytikaErrorCode` tells the case, and never throws from a write.
* Adds `startAnalytikaForTest`, `abandonAnalytikaForTest` and `waitForAnalytikaDescription` in `package:fiber_services_analytika/testing.dart`.
* Names every boolean with `is` in the affirmative: `EventSelection.isExisting`.
