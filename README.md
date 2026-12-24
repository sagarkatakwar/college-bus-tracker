# College bus tracker

A phone app that shows where our college bus is, which stop comes next and roughly when it arrives. I built it for the bus from Lokmanya Nagar to SVPCET College in Nagpur.

**[Open the live demo](https://sagarkatakwar.github.io/college-bus-tracker/)** (the bus number, 3291, is already filled in) or see [my other projects](https://sagarkatakwar.github.io).

[![Tests](https://github.com/sagarkatakwar/college-bus-tracker/actions/workflows/tests.yml/badge.svg)](https://github.com/sagarkatakwar/college-bus-tracker/actions/workflows/tests.yml)

> Demo mode: simulated data, original hardware is no longer connected.

![Pipeline: GPS is matched to the bus route, phone motion becomes standing or moving, and a Kalman filter combines them into a position on the map with a circle of uncertainty.](docs/pipeline.svg)

*Figure 1. How the app follows the bus when GPS drops out. The circle covers two standard deviations, and the gap shown is a typical one from a simulated ride, off by 89 m. The live demo runs without the motion input.*

<img src="docs/screenshots/track.png" width="260" alt="Map with the bus on its route, the next stop and the arrival time"> <img src="docs/screenshots/route.png" width="260" alt="List of the 12 stops, with the ones already passed ticked"> <img src="docs/screenshots/ask.png" width="260" alt="Questions about the bus with short answers">

## Results

Not measured on real rides yet. In a typical 60 second gap on a simulated ride, the estimate was 89 m off. I picked the settings by hand on simulated rides, so that number shows the code works and not how well it does on a real road.

| GPS gap | Last GPS point | Route at last speed | Filter, no motion | Filter |
|---|---|---|---|---|
| 30 s | [ADD RESULT] | [ADD RESULT] | [ADD RESULT] | [ADD RESULT] |
| 60 s | [ADD RESULT] | [ADD RESULT] | [ADD RESULT] | [ADD RESULT] |
| 120 s | [ADD RESULT] | [ADD RESULT] | [ADD RESULT] | [ADD RESULT] |

To fill this in, I record the same bus route at least three times, in the same direction, with the free [Sensor Logger](https://github.com/tszheichoi/awesome-sensor-logger) app. Location and Accelerometer need to be on. Then I unzip each export into its own folder and run:

```
dart run tool/test_rides.dart rides/first rides/second rides/third
```

The first ride only draws the road. In the others, the tool hides GPS every 45 seconds and compares each method with the points it hid. `rides/` is ignored by git, because a recording shows where I travel. `dart run tool/test_rides.dart --simulated` checks that the tool runs.

## How it works

1. A NEO-6M GPS module on the bus gave the position to an ESP32.
2. The ESP32 sent it as JSON over HTTP, using a SIM800L GSM module.
3. Supabase stored each reading in a table called `gps_data`.
4. The app listened to that table and moved the bus on the map.

DC-DC buck converters powered the unit from the bus. The ESP32 firmware is not in this repo, and the original Supabase project is gone.

### When GPS drops out

A bus loses GPS under flyovers and between tall buildings, and the GSM link drops too. The old app kept showing the last point as if the bus had stopped there.

The app now follows the bus with a small Kalman filter. It tracks two numbers, how far along the route the bus is and how fast it is going. When GPS goes quiet, the filter keeps moving along the road, slides back to the usual speed on this trip, and draws a circle that grows as it gets less sure. After five minutes it stops guessing and says GPS is lost. Press **Cut GPS** in the demo to see this next to the real position.

With recorded rides, the filter also uses the phone's motion sensor to tell a standing bus from a moving one. The original bus unit had no motion sensor, so the live app can't do that yet.

### What the demo does

A simulated bus drives the real 27 km morning route on a loop, at 20 times normal speed. It slows down for stops and waits at each one. Only the source of the readings is fake. The map, next stop and arrival time use the same code as they would with a real bus.

The driver and the college phone numbers in the app are samples.

## What went wrong first

- The old map screen kept asking the database for data in a loop, and opened a new connection every few seconds. It now listens once.
- The next stop could be one behind the bus. It now follows the order of the route.
- Arrival time and speed were calculated but never shown.
- Old GPS readings showed as live. The app now estimates the position for a few minutes, then says when the bus was last seen.
- The "AI assistant" was keyword matching and made up delays. It is now called Ask, and only answers from the bus position and the stop list.
- I left out the login, admin and driver screens, because nothing in the app opened them.

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install). I used 3.29.3.

```
flutter pub get
flutter run -d chrome
```

To use a real bus, create a Supabase table `gps_data` with `id`, `latitude`, `longitude`, `speed` and `timestamp`, and turn on realtime for it. Copy `configs/config.example.json` to `configs/config.json`, fill in your project's URL and anon key, then run:

```
flutter run --dart-define-from-file=configs/config.json
```

`configs/config.json` is ignored by git. The switch between demo and real data is `DEMO_MODE` in that file.

Run the tests with `flutter test`.

## Files

| File | What it does |
|---|---|
| `lib/services/bus_feed.dart` | Picks the demo bus or the real one |
| `lib/services/demo_bus.dart` | The simulated bus |
| `lib/services/supabase_feed.dart` | Reads real positions |
| `lib/services/trip_progress.dart` | Works out the current stop, next stop and arrival time |
| `lib/services/position_filter.dart` | Follows the bus when GPS is missing |
| `lib/services/route_line.dart` | Turns a position into metres along the route |
| `lib/services/still_detector.dart` | Tells a standing bus from a moving one |
| `lib/data/bus_route.dart` | Stops and scheduled times |
| `tool/` | Tests the filter on recorded rides |

## Limits

- Arrival time is the distance between stops in straight lines divided by the current speed, or by 30 km/h when the bus is slow. It ignores traffic and bends in the road.
- The return trip has no scheduled times, and assumes the bus uses the same road back.
- This version is tested in a browser and with `flutter test`. It has not been tested on an Android phone or with the original hardware.

## Credits and license

Map and road data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). The route was drawn once with [OSRM](https://project-osrm.org/). The code is under the [MIT license](LICENSE).
