# StepTrack Deep Root-Cause Investigation

## Scope and evidence status

This report is based on the workspace code, Android dumps, and the device responses received. No source/configuration/Gradle file was modified. The only created/updated outputs are this report and `diagnostics/`.

## Executive summary

**CONFIRMED:** The app has no GetX dependency or GetX state/controllers/bindings in `pubspec.yaml` or `lib/`; tracking is a singleton Dart service shared through listeners. **CONFIRMED:** Native sensor registration is not in a persistent native service; it is an `EventChannel` handler in `MainActivity`, so it exists only while the Flutter engine/native Activity channel is alive. **CONFIRMED:** The app starts tracking from `MainNavigation.initState()` and `HomeScreen` lifecycle/init paths, not from a boot/native daily-tracking service. **CONFIRMED:** Navigation uses an `IndexedStack`, so Home/Reports remain in the widget tree, but the tracking singleton and native channel still have lifecycle/engine constraints. **CONFIRMED:** `ACTIVITY_RECOGNITION` and POST_NOTIFICATIONS are currently denied on the Vivo test device. **CONFIRMED:** The Vivo exposes both step-counter and step-detector hardware features/sensors and sensorservice shows those sensors. **CONFIRMED:** `com.example.step_counting` is not in the deviceidle whitelist.

The strongest code risks are Flutter-engine-bound sensor listening, no native persistence/service/boot receiver, no independent session/sensor separation, and counter baseline/restart logic. Internet is not in the step path, but connectivity can be confused with tracking failure by some OEM/background behavior. The incomplete walk-test sequence means intermittent/live-update claims remain SUSPECTED.

## 1. Root causes ranked

1. **SUSPECTED, high — tracking is coupled to Flutter/native Activity lifetime**
   - `MainActivity.configureFlutterEngine()` installs the EventChannel and registers the sensor only in `onListen()` (`MainActivity.kt:20-64`). `onCancel()` unregisters it (`MainActivity.kt:65-69`). EventChannel subscriptions are engine/activity-lifetime scoped.
   - `MainNavigation.initState()` starts tracking (`main_navigation.dart:57`). Home starts it again in init/resume (`home_screen.dart:94-114`).
   - Consequence: remove-from-recents/process death/engine teardown cannot guarantee native tracking or persistence. This also explains why counting may appear to begin when the app opens, but cannot be proven as the sole cause.

2. **CONFIRMED, high — no native background tracking service or boot receiver**
   - `AndroidManifest.xml:2-5` declares permissions and boot permission, but has no service, boot receiver, or foreground-service declaration.
   - Sensor registration is only in `MainActivity.kt`.
   - A counter cannot be persisted/recovered natively when Flutter is absent. Boot/force-stop restart behavior therefore cannot be established by code.

3. **CONFIRMED, high — session start/pause/resume is separate from tracking and can expose baseline bugs**
   - Session baseline is the displayed daily `_steps` (`home_screen.dart:350-355`); pause stores session steps (`366-371`); resume sets baseline `_steps - pausedSessionSteps` (`374-378`). This is offset arithmetic, but session remains based on the shared daily counter and UI updates.
   - Starting a session does not itself register the sensor, which is correct. However `_tracking.start()` is called in navigation/Home and sensor subscription state is singleton; session/UI cannot be the source of truth.

4. **SUSPECTED, high — counter reset/reboot/daily rollover logic may misattribute increments**
   - `_processStepCount` handles stored date, reboot raw decrease, and baselines (`step_tracking_service.dart:176-235`).
   - Reboot reset preserves `_todaySteps` and sets `_baseline = event - _todaySteps` (`226-228`). This can work for one decrease, but cannot distinguish reboot reset from a sensor counter change/restore and cannot recover pre-reboot post-midnight steps.
   - Midnight rollover uses previous raw as baseline and can count `event - previousRaw` (`step_tracking_service.dart:187-195`), but split-midnight accounting and time-zone/clock changes are SUSPECTED without tests.

5. **CONFIRMED, medium — permission denial blocks start and the installed package currently lacks grants**
   - `StepTrackingService.start()` requests permission and emits required/denied states (`step_tracking_service.dart:97-130`). Native sensor registration can require `ACTIVITY_RECOGNITION`.
   - `dumpsys package` showed ACTIVITY_RECOGNITION=false and POST_NOTIFICATIONS=false.

6. **SUSPECTED, medium — listeners/subscriptions and retries can cause intermittent UI**
   - Home subscribes once during initialization and cancels on dispose (`home_screen.dart:107-114, 286-291`). Navigation does not dispose MainNavigation/Home due IndexedStack, but app/widget recreation can.
   - Sensor timeout cancels subscription and emits unavailable (`step_tracking_service.dart:151-161`). Error/done schedules 3-second `start()` retry (`285-299`), and `start()` is guarded by `_subscription != null` and `_startInProgress`.
   - This is plausible to explain freezes/restarts, but no device log proves a cancel/reconnect race.

7. **SUSPECTED, medium — UI and reports may not be a single source of truth**
   - Home listens to the tracking stream and writes in-memory ActivityRecords (`home_screen.dart:132-172`) plus repository persistence on each sensor event (`step_tracking_service.dart:245-283`).
   - Reports subscribe to `ActivityRepository.updates` (`reports_screen.dart:65-91`) and reload records.
   - Both derive from separate in-memory/persisted copies, but repository updates and sensor stream are intended to be same source. Duplicate timing/refresh races are SUSPECTED.

8. **CONFIRMED, lower — no accelerometer fake-step fallback**
   - Native code chooses counter first, detector fallback (`MainActivity.kt:43-47`). There is no accelerometer-derived fake counting.

## 2. Current architecture

```text
TYPE_STEP_COUNTER / TYPE_STEP_DETECTOR
  -> MainActivity SensorManager listener (onListen)
  -> step_counting/sensor_events EventChannel
  -> StepTrackingService (singleton, SharedPreferences, in-memory baselines)
  -> broadcast state stream
  -> Home subscriber / session offset math
  -> ActivityRepository (SharedPreferences)
  -> Reports subscriber/reload
```

The sensor is not native-persistent; Flutter's singleton is not a native service; ActivityRepository and tracking preferences are separate persistence stores; session repository is separate.

## 3. Recommended architecture

```text
Hardware counter (preferred; detector only as constrained fallback)
  -> native Android tracking service
  -> native persistent Store (counter, baseline, daily totals, midnight/reboot metadata)
  -> native EventChannel/stream + local replay
  -> StepRepository
  -> shared in-memory/rx GetX state (or equivalent app-wide state)
  -> Home / Reports / Session

Session: start/end timestamps + immutable offset boundaries
```

The session must never register/unregister the sensor or own the daily counter. It may read the shared daily offset at start/end and persist session-specific boundaries.

## 4. Why current implementation fails

- Tracking begins in Flutter, not when permission is granted; session start is not required but app start/lifecycle triggers start.
- Process removal/Flutter engine teardown can remove/cancel the channel listener.
- Native code has no offline-safe native data store or boot receiver.
- Lock/remove recents behavior is OEM/process dependent and cannot be guaranteed by an app-only `MainActivity` listener.
- Vivo OEM restrictions must be separately enabled; battery/deviceidle evidence shows the app is not whitelisted.
- Permission denial is confirmed and makes reliable sensor access impossible until granted.
- Reboot counter reset is handled heuristically and cannot be claimed complete.
- Reports/Home use repository copies and no native persisted canonical source.

## 5. Components to replace/fix

- Replace `MainActivity`-owned sensor-only channel with native tracking service/receiver plus channels.
- Add canonical native/local persistence (not SharedPreferences-only from Flutter).
- Replace/centralize Dart StepTrackingService around repository stream/state.
- Keep session repository separate and offset-based.
- Standardize midnight rollover/time-zone handling and reboot metadata.
- Add permission/sensor/status surfaces.
- Add native boot handling where Android restart rules permit.
- Keep counter preferred; detector should not be silently mixed with counter. No accelerometer fake steps.

## 6. Required permissions and manifest declarations

- `ACTIVITY_RECOGNITION` runtime permission for Android sensor access.
- `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_HEALTH`, and Android 14+ health service type declaration if continuous tracking uses a foreground service.
- `POST_NOTIFICATIONS` runtime permission for Android 13+ foreground notification.
- `RECEIVE_BOOT_COMPLETED` only if boot start is attempted and receiver rules permit it.
- Service manifest: `android:foregroundServiceType="health"`.
- `FOREGROUND_SERVICE_HEALTH` declared for Android 14+ health foreground service.
- Sensor feature(s) optional, not required to compile: detect and report missing hardware.

Official references:
- Motion sensors: https://developer.android.com/develop/sensors-and-location/sensors/sensors_motion
- Foreground services: https://developer.android.com/develop/background-work/services/fgs
- Foreground service types: https://developer.android.com/develop/background-work/services/fgs/service-types
- Activity recognition/runtime permissions: https://developer.android.com/about/versions/10/privacy/changes#physical-activity

## 7. Background strategy, including Vivo settings

Use an Android foreground service for continuous/noticeable tracking only if product requirements justify the persistent notification and use a declared `health` foreground service type. A sensor-only Service in Flutter's engine is not sufficient. Native boot handling should be constrained by Android 15 force-stop/restart rules and OEM behavior.

Vivo/Y04 settings to have the user enable/verify (exact menu names vary):
- allow “Autostart,” background activity/data, and high/standard background power for StepTrack;
- disable battery optimization/power-intensive restriction for StepTrack;
- allow “lock-screen/autostart,” if present;
- review notification and physical activity permissions;
- keep sensor permission granted;
- in Vivo battery/background managers, exclude StepTrack from cleanup and recents-killing policies.

**CONFIRMED:** app is absent from deviceidle whitelist. **SUSPECTED:** OEM restrictions may affect process continuity; Vivo UI/process settings require manual verification.

Android 15/force-stop: boot restart behavior is limited after force stop and package/user state must be considered. Native receivers should not claim guaranteed tracking after force-stop.

## 8. Offline strategy

No internet is required by the current step code. Native persistence must continue offline. Queue/sync is unnecessary for step counting unless a later cloud feature is added. Current SharedPreferences is not native-service persistence; migration to native SQLite/DataStore/Room or equivalent canonical store is recommended.

## 9. Battery/performance

- Hardware counter is lowest complexity and generally lower overhead than detector or accelerometer processing.
- Sensor batching/reporting: `100_000` microseconds (~100 ms) is passed in `registerListener`; Android sensor batching latency may differ by sensor/implementation and is not a guarantee.
- Counter wake behavior varies; service and OEM configuration determine whether background updates continue.
- Foreground service has battery/user-noticeability cost and notification requirements.
- Avoid accelerometer sampling or software fake counting.
- Avoid high-frequency persistence; coalesce, persist meaningful changes and lifecycle/midnight boundaries.

## 10. Step-by-step implementation plan

1. Native design spike: Android sensor availability, permission state, counter semantics, reboot baseline, and lifecycle.
2. Add native tracking service, health foreground service declaration/type/permission/notification, boot receiver only where justified.
3. Implement canonical native store and migration/recovery.
4. Implement counter-as-primary/detector fallback policy with explicit source metadata and no dual-source duplication.
5. Implement EventChannel plus initial snapshot/replay.
6. Replace Dart singleton as canonical UI state? Keep repository/service but make native store the source of truth.
7. Define session offsets (start/end raw/daily offsets) and never sensor lifecycle.
8. Implement midnight/time-zone/clock-reset logic and explicit unrecoverable gap reporting.
9. Standardize permission/sensor unavailable UX.
10. Run real-device matrix including reboot, force-stop caveat, lock, OEM settings, recents, offline, and midnight.

## 11. Real-device test cases / expected results

| Case | Expected |
|---|---|
| Grant permission, app never starts session | Counter tracking begins and daily total updates |
| Permission denied/missing sensor | Clear status; no fabricated steps |
| Navigate screens | Daily total unchanged/continues identically; no listener teardown |
| Lock 10 min | Native persistence continues according to OEM/foreground policy; no loss known vs unknown |
| Remove app recents | With foreground strategy/OEM allowed, tracking continues; otherwise UI accurately reports limitation |
| Internet off | All tracking/storage unchanged |
| Reboot | Cannot promise pre-reboot steps; continue with documented counter reset and recovery policy |
| Midnight | Single rollover, no duplicate/lost boundary steps; timezone/clock changes handled explicitly |
| Force stop | Android restart restrictions apply; do not promise boot restart |
| Counter/detector both present | Counter only; no duplicate detector/counter counting |

## 12. Device diagnostics

**CONFIRMED:**
- features: `android.hardware.sensor.stepcounter` and `android.hardware.sensor.stepdetector`.
- sensorservice lists Step Detector and Step Counter, both requiring ACTIVITY_RECOGNITION.
- package: `com.example.step_counting` installed.
- ACTIVITY_RECOGNITION=false and POST_NOTIFICATIONS=false.
- no app entry in deviceidle whitelist.
- requested services dump was saved; no tracked app foreground/background service could be confirmed from code/dump.

Walk test results submitted but not reliable enough for root-cause conclusions:
- no-session test: actual 186, shown 311, elapsed 1:30; app-state reply was “all”.
- active-session test: actual “30 step”, shown 100, elapsed “witout time test in foregroung and lock screen”; app state “all”.
- navigation test: numeric fields unreported/placeholder and behaviour “Freezes then resumes”; follow-up cancelled.

These responses are recorded, but exact test setup/state must be repeated before claiming a pass/fail.

## 13. Phase comparison

| Approach | Accuracy/latency | Battery | Background reliability | Android 15 | Complexity |
|---|---|---|---|---|---|
| TYPE_STEP_COUNTER | Best available hardware cumulative counter | Low/moderate | OEM-dependent; native service needed | Permission, foreground rules apply | Low-native/medium-system |
| TYPE_STEP_DETECTOR | Event granularity | Moderate | Wake/delivery/OEM-dependent | Permission; special trigger | Medium |
| Foreground service | Depends on sensor | User-visible cost | Stronger than engine-only | Health type/permissions/notification required | High |
| Flutter-only lifecycle | Limited to engine/app lifetime | Variable | Poor for process/deep background | OEM/process constrained | Low initial |
| Native persistence/recovery | Not an accuracy source; improves continuity | Low | Improves restart/midnight/recovery | Robust native design | High |

## 14. Code findings and responsible files

- [Step tracking singleton and persistence](/C:/Users/amc/Desktop/step_counting/lib/services/step_tracking_service.dart:34) — CONFIRMED.
- [Baseline/rollover/reboot logic](/C:/Users/amc/Desktop/step_counting/lib/services/step_tracking_service.dart:176) — CONFIRMED.
- [MainNavigation tracking start](/C:/Users/amc/Desktop/step_counting/lib/navigation/main_navigation.dart:57) — CONFIRMED.
- [Home tracking lifecycle/start](/C:/Users/amc/Desktop/step_counting/lib/screens/home/home_screen.dart:94) — CONFIRMED.
- [Session baseline/pause/resume](/C:/Users/amc/Desktop/step_counting/lib/screens/home/home_screen.dart:350) — CONFIRMED.
- [Native channels and sensor listener](/C:/Users/amc/Desktop/step_counting/android/app/src/main/kotlin/com/example/step_counting/MainActivity.kt:20) — CONFIRMED.
- [Manifest permissions only](/C:/Users/amc/Desktop/step_counting/android/app/src/main/AndroidManifest.xml:1) — CONFIRMED.
- [Application ID and SDK](/C:/Users/amc/Desktop/step_counting/android/app/build.gradle.kts:16) — CONFIRMED.
- [Reports activity subscription/reload](/C:/Users/amc/Desktop/step_counting/lib/screens/reports/reports_screen.dart:65) — CONFIRMED.

No GetX or step plugin source was found in the manifest/pubspec/native plugin registrant inspected; pubspec has no GetX dependency (`pubspec.yaml:22-38`) and no pedometer/sensor package (`pubspec.yaml`, `pubspec.lock`). This differs from the project premise in the request and should be rechecked if the workspace snapshot is stale.
