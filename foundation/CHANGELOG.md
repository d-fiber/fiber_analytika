## 3.0.0

### Breaking changes

* The DAOs read and delete through selections: a selector names the rows, such as `daos.visits.session(id)` or `daos.runs.key(id)`, and its operation reads, follows or deletes them (`get()`, `stream()`, `count()`, `exists()`, `delete()`). Migration: replace each call by the line of its row below.

  | Removed | Replacement |
  | --- | --- |
  | `AnalytikaDaos.open(database:, keys:)` | `AnalytikaDaos()` then `await daos.initialize(database:, keys:)` |
  | `AnalytikaDaos.inMemory()` | `AnalytikaDaos()` then `await daos.initialize(isInMemory: true)` |
  | `AnalytikaDaos(tables)` | `AnalytikaDaos(tables: tables)` then `await daos.initialize()` |
  | `AnalytikaDaos.close()` | `await daos.dispose()` |
  | `AnalytikaTables.open(...)`, `AnalytikaTables.inMemory()` | `AnalytikaTables()` then `await tables.initialize(...)` |
  | `AnalytikaTables.close()` | `await tables.dispose()` |
  | `AnalytikaDao.close()` | `dispose()` |
  | `ContextDao.deleteUnused()` | `unused.delete()` |
  | `EventDao.lines(filter:, limit:)` | `where(filter).get(limit:)` |
  | `EventDao.count(filter:, limit:)` | `where(filter).count(limit:)` |
  | `EventDao.exists(filter)` | `where(filter).exists()` |
  | `EventDao.countsByName()` | `nameCounts()` |
  | `InsightDao.countInHeatmap(...)` | `countTap(...)`, also on `ScreenRecords` |
  | `InsightDao.replayOf(session)` | `replay(session).get()` |
  | `InteractionDao.linesOf(session)` | `session(session).lines()` |
  | `InteractionDao.ofKinds(sessionId:, kinds:)` | `kinds(session:, kinds:).get()` |
  | `InteractionDao.countOf(kind)` | `kind(kind).count()` |
  | `PurgeDao.deleteSessions(keep:, keepRun:, before:, after:)` | `sessions(keep:, keepRun:, before:, after:).delete()` |
  | `RunDao.find(id)` | `key(id).get()` |
  | `RunDao.changesOf(id)` | `key(id).changes()` |
  | `RunDao.changesBetween(run:, kind:, from:, to:)` | `key(run).changes(kind:, from:, to:)` |
  | `SessionDao.find(id)` | `key(id).get()` |
  | `SessionDao.count()` | `all.count()` |
  | `SettingDao.values()` | `all.get()` |
  | `SettingDao.save(key:, value:)` | `key(key).save(value)` |
  | `SettingDao.saveOnce(key:, value:)` | `key(key).insert(value)` |
  | `VisitDao.ofSession(session)` | `session(session).get()` |
  | `VisitDao.find(id)` | `key(id).get()` |
  | `VisitDao.scrollsOf(ids)` | `keys(ids).scrolls()` |
  | `VisitDao.sectionsOf(ids)` | `keys(ids).sections()` |
  | `VisitDao.countOf(screen)` | `screen(screen).count()` |
  | `VisitDao.writeCounters(visit, ...)` | `writeCounters(visit: visit, ...)` |
  | `AnalytikaFeed.changedAll()` | `deleted()` |
  | `AnalytikaLink.open(...)` | `AnalytikaLink.initialize(...)` |
  | `AnalytikaLink.isOpen` | `AnalytikaLink.isInitialized`, an `Observable<bool>` |
  | `AnalytikaLink.close()` | `AnalytikaLink.dispose()` |
  | `AnalytikaLink.startSession(session, arrival:, now:)` | `startSession(session: session, arrival:, now:)` |
  | `AnalytikaScreenPort.flush(isNotifying:)` | `flush(isNotifying)` |

* `AnalytikaDaos` mixes in `Initializable` of `fiber_observable`: `isInitialized` tells when `initialize()` completed, and a transaction before it throws a `NotInitializedError`.
* `guardWrite` no longer writes a failed write to the console: it reports a `WriteFailure` to `AnalytikaIssues.stream`, which an app listens to and logs. Migration: listen to `AnalytikaIssues.stream` to keep seeing them.

### Changes

* Adds `EventLineSelection`, `InteractionSelection`, `PurgeSelection`, `RunAtKey`, `SettingAtKey`, `SettingSelection` and `VisitSelection`, the selections of the DAOs, and `AnalytikaIssue`, `WriteFailure` and `AnalytikaIssues`.
* Requires `fiber_database` 3.1.0, `fiber_observable` 4.0.0 and `fiber_parity` 3.0.0 or later, their latest versions.

## 2.1.2

* A JSON column holding a text that is not JSON, as a damaged row, reads as an empty object instead of throwing a `FormatException`, as a column holding other JSON already did: one such row no longer stops every read and export that meets it.

## 2.1.1

* Requires `fiber_database` 2.0.1 and `sqlite3` 3.9.4 or later, their latest versions.

## 2.1.0

* `PurgeDao.deleteSessions` takes an `after`: with `before`, the sessions, runs and days of use dated after it are deleted too, so that a row written while the clock of the device was ahead does not outlive the retention.
* `MonotonicClock` absorbs a step back of the clock of the device of up to `MonotonicClock.maxStepBack`, one day: a larger one is a correction of a wrong clock, and the times follow the clock again, so that one reading far in the future no longer shifts every later time.
* Requires `fiber_database` 2.0.0 and `fiber_parity` 2.0.0 or later, their latest versions. The values compare with the stricter equality of `fiber_parity` 2: a map keyed by NaN compares its values, a set or a map with an equality of its own is compared by its contents, and an `int` equals a `double` only when the `double` holds exactly that `int`.

## 2.0.0

* Nothing dated outlives the retention any more: the version 4 of the module drops `analytika_event_firsts` and `analytika_features` with their rows. The first times are read from the events kept (`EventDao.firstAt`), and the uses of the features from `analytika_feature_uses` (`InsightDao.featureTotals`), deleted with their session.
* Breaking: removes `EventFirstRow`, `EventDao.firstOf`, `FeatureRow` and `InsightDao.features`. `InsightDao.countFeature` writes only the uses of the session.

## 1.1.0

* `PurgeDao.deleteSessions` also deletes the days of use before the calendar day of its `before`, so that the purge of the retention leaves no older day behind. A clearing of every session keeps them.
* Adds the table `analytika_feature_uses` (`FeatureUseRow`): the uses of each feature by session, deleted with its session. `InsightDao.countFeature` writes it too, and `InsightDao.featureTotals` adds it up into `FeatureTotals`, for the sessions kept.
* Adds `EventDao.firstAt`, the first time of an event name in the events kept, and `SessionDao.isFirstKept`, whether the first session of the app is still kept.
* The version 3 of the module creates `analytika_feature_uses`.
* Requires `fiber_database` 1.2.2 or later, its latest version.

## 1.0.6

* Requires `fiber_database` 1.2.1 or later, its latest version.

## 1.0.5

* Requires `fiber_database` 1.1.3 or later, its latest version.

## 1.0.4

* Requires `fiber_database` 1.1.2 or later, its latest version.

## 1.0.3

* Requires `fiber_database` 1.1.1 or later, its latest version.

## 1.0.2

* Requires `fiber_database` 1.1.0 or later, its latest version.

## 1.0.1

* Requires `fiber_database` 1.0.1, `fiber_parity` 1.0.1, `clock` 1.1.3, `material_ui` 1.14.0, `meta` 1.19.0 and `sqlite3` 3.9.3 or later, their latest versions.

## 1.0.0

* Adds the tables of the analytics, in the module `analytika` of the encrypted database the app shares, with their history so that a device that updates keeps what it recorded. Version 2 deletes the setting of key `consent` a device kept from version 1.
* Adds `AnalytikaDaos`, opened with `open` or `inMemory`, which gives one DAO per family of tables: `settings`, `contexts`, `sessions`, `visits`, `interactions`, `events`, `insights`, `runs` and `purge`, with `transaction` to make several writes one commit.
* Reads the sessions, visits, interactions, custom events, heatmaps, feature uses, replays and launches back as rows, and adds up the totals of the screens in one statement each.
* Adds `EventFilter` to read the custom events by name, session and time range.
* Deletes the sessions and launches started before a date with `PurgeDao.deleteSessions`, keeping the ones being recorded.
* Adds `package:fiber_analytika/recording.dart`, the library of the app, which writes the visits of the screens and reads or deletes nothing.
* Adds `AnalytikaLink`, where the sessions of the services and the screens of the app meet, with `AnalytikaScreenPort`, `LiveSession`, `ScreenRecords` and `DaoScreenRecords`.
* Adds `AnalytikaFeed`, which tells the reads which tables were written, once per burst of writes.
* Adds the values both sides name, such as `ScreenName`, `SectionName`, `SessionId`, `AnalytikaId`, `AnalytikaContext`, `InteractionDraft` and `SectionOptions`.
* Keeps the captures made before the analytics open with `PendingCaptures`, the oldest dropped past its limit.
* Adds `MonotonicClock`, whose time never goes back while the analytics run, and `ActiveClock`, which counts a time that runs and pauses, such as the time in the foreground.
* Logs a failed write with `guardWrite` instead of breaking the app.
* Names every boolean with `is` in the affirmative: `isNotifying:` of `AnalytikaLink`, `AnalytikaScreenPort` and `ScreenRecords`.
