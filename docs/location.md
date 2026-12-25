# Location

This page is about the iPhone app. Source paths without a root, such as `App/` or `Screens/`, are inside `apps/ios/JRStationsMap/`.

The app uses the person's position for four things: the map opens on the nearest JR station, the map shows where they are and can go back there, the station sheet shows how far the station is and how long the walk takes, and Search shows how far each station and place is. It asks for "when in use" only. The position stays in memory on the phone: it is never saved, logged or sent by the app.

| Part | File |
| --- | --- |
| Core Location behind a protocol, so tests can replace it | `Location/LocationSource.swift` |
| Access, the current position and when to read it | `Location/LocationModel.swift` |
| Which positions are usable and which count as a move | `Location/UserFix.swift` |
| Distance and walking time on the station sheet | `Location/StationTrip.swift` |
| Where the map goes, and what the button does | `Stations/MapLocator.swift` |

## What the map does

```mermaid
flowchart TD
    A[Map appears] --> B{permission?}
    B -->|not asked, denied or restricted| K[stays on Kyoto]
    B -->|allowed| F[first position, at most 5 minutes old]
    F --> M{map moved or station tapped already?}
    M -->|yes| S[leaves the map alone]
    M -->|no| R{JR station within 150 km?}
    R -->|no| K
    R -->|yes| O[opens on the nearest station with the person in view]
    O --> E{position within 500 m?}
    E -->|no| F2[corrects itself once a position within 500 m arrives, unless the map was moved]
    E -->|yes| D[done, later positions only move the marker]
```

- The button above the sheet asks for permission the first time, goes back to the person when allowed, points to Settings when denied, and says so when the nearest station is over 150 km away or no position can be found.
- "No position can be found" means 10 seconds without one while access is allowed, or an error that ends the search. Core Location's `locationUnknown` is not one: it means "not yet", the system keeps looking, and the app ignores it. The time the person takes to answer the permission alert does not count.
- The first screen has one button, "Continue", and it always opens the system's permission alert. Apple does not allow a second button there that goes around the alert. Someone who does not allow access gets the map on Kyoto.
- A station is selected once on opening: the nearest one, or Kyoto without a usable position. After that only a tap on a station or the button above the sheet selects another. Moving or zooming the map selects nothing, and the sheet stays on the last selected station.
- Pulling the sheet down leaves no station selected. It stays that way while the map moves, and also when a better position arrives, until a tap on a station or the button above the sheet.
- With approximate location the map shows a circle instead of a dot, and distances shorter than the uncertainty are left out.
- Distances over 3,000 km are left out.
- The walk is the straight line times 1.2 at 80 m a minute, the same rule as the walks in the data. It is left out over 60 minutes and with approximate location.
- The position is read while the map is on screen. Opening a station or a line stops it.

Apple Maps downloads the map of the area on screen, as in any app that uses MapKit.

## Testing it

`FakeLocationSource` drives `LocationModel` in unit tests. `LocationUITests` drags and pinches the map to prove that nothing gets selected, and answers the real system prompt in the simulator with a simulated position: near a station, denied, and far from Japan. Every other UI test starts with the permission not asked (`AppLaunch.app` resets it), so the map starts on Kyoto.
