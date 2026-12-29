# TouchWall

TouchWall uses an iPhone with rear LiDAR to estimate when a fingertip touches a projected image. An Android projector receives gesture coordinates over the local network. The phone processes camera frames, depth and optional audio locally.

**Experimental · 0.1.0** — The reference devices are an iPhone 12 Pro and an HY320 projector. Physical contact detection, network pairing between devices and projector firmware compatibility still need real-world testing. A finger that stops just above the wall can look like contact.

## How it works

1. The Android Receiver displays five ArUco markers. The Camera app estimates the four projection corners and fits a plane to depth samples from the empty wall.
2. Nine guided touches calibrate fingertip thickness and position. The projector remote confirms each contact independently.
3. Vision tracks the index finger. The contact detector uses depth confidence, approach speed, deceleration, dwell time and release hysteresis.
4. The iPhone sends events over an authenticated WebSocket connection to the projector. The Receiver can draw them in its lab or dispatch gestures through Android Accessibility when explicitly enabled.

Both devices need a shared private IPv4 network. No cloud relay, internet connection, computer, root access or ADB is required during operation. Wi-Fi Direct is not implemented.

## Get started

Build the [Android and iOS apps](docs/BUILD.md), then follow [installation](docs/INSTALL.md) and [calibration](docs/CALIBRATION.md). Start with Accessibility disabled. Test the green targets and no-contact trials before enabling external gestures.

| Directory | Contents |
| --- | --- |
| [android](android) | Kotlin receiver, Android TV navigation, local TLS server and touch lab |
| [ios/TouchWallCamera](ios/TouchWallCamera) | SwiftUI, ARKit, Vision and xtool package for iOS 16+ |
| [ios/TouchWall.xcodeproj](ios/TouchWall.xcodeproj) | Xcode project referencing the same sources |
| [shared](shared) | Protocol, JSON schema and sample message |
| [tests](tests) | Cross-platform verification scripts |

## Further reading

[Compatibility](docs/COMPATIBILITY.md) · [Security](docs/SECURITY.md) · [Protocol](docs/PROTOCOL.md) · [Testing](docs/TESTING.md) · [Troubleshooting](docs/TROUBLESHOOTING.md) · [Implementation status](PROGRESS.md) · [Changelog](CHANGELOG.md)
