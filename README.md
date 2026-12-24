# College bus tracker

A phone app that shows where our college bus is, which stop comes next and roughly when it arrives. I built it for the bus from Lokmanya Nagar to SVPCET College in Nagpur.

**[Open the live demo](https://sagarkatakwar.github.io/college-bus-tracker/)** (the bus number, 3291, is already filled in)

> Demo mode: simulated data, original hardware is no longer connected.

<img src="docs/screenshots/track.png" width="260" alt="Map with the bus on its route, the next stop and the arrival time"> <img src="docs/screenshots/route.png" width="260" alt="List of the 12 stops, with the ones already passed ticked"> <img src="docs/screenshots/ask.png" width="260" alt="Questions about the bus with short answers">

## How it worked with the hardware

1. A NEO-6M GPS module on the bus gave the position to an ESP32.
2. The ESP32 sent it as JSON over HTTP, using a SIM800L GSM module.
3. Supabase stored each reading in a table called `gps_data`.
4. The app listened to that table and moved the bus on the map.

DC-DC buck converters powered the unit from the bus. The ESP32 firmware is not in this repo, and the original Supabase project is gone.

## What the demo does

A simulated bus drives the real 27 km morning route on a loop, at 20 times normal speed. It slows down for stops and waits at each one. Only the source of the readings is fake. The map, next stop and arrival time use the same code as they would with a real bus.

The driver and the college phone numbers in the app are samples.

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

## Where things are

| File | What it does |
|---|---|
| `lib/services/bus_feed.dart` | Picks the demo bus or the real one |
| `lib/services/demo_bus.dart` | The simulated bus |
| `lib/services/supabase_feed.dart` | Reads real positions |
| `lib/services/trip_progress.dart` | Works out the current stop, next stop and arrival time |
| `lib/data/bus_route.dart` | Stops and scheduled times |

## What I changed for this version

- The old map screen kept asking the database for data in a loop, and opened a new connection every few seconds. It now listens once.
- The next stop could be one behind the bus. It now follows the order of the route.
- Arrival time and speed were calculated but never shown.
- Old GPS readings showed as live. Anything older than 2 minutes now says when the bus was last seen.
- The "AI assistant" was keyword matching and made up delays. It is now called Ask, and only answers from the bus position and the stop list.
- I left out the login, admin and driver screens, because nothing in the app opened them.

## Limits

- Arrival time is the distance between stops in straight lines divided by the current speed, or by 30 km/h when the bus is slow. It ignores traffic and bends in the road.
- The return trip has no scheduled times.
- This version is tested in a browser and with `flutter test`. It has not been tested on an Android phone or with the original hardware.

Map and road data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). The route was drawn once with [OSRM](https://project-osrm.org/).
