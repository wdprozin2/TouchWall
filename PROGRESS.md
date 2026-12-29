# Implementation status

Version 0.1.0 is an experimental native prototype. The main acceptance test still requires a physical projector and phone.

| Area | Implemented | Outstanding |
|---|---|---|
| Android | TV navigation, diagnostics, local lab, Accessibility gestures | Firmware testing, broader app support, long-running memory measurements |
| Network | WSS, pinned certificate, QR approval, discovery and short reconnect window | Device-to-device testing and multiple trusted-device management |
| Geometry | Automatic and manual corners, robust projection and plane fitting | Optical calibration under glare and strong keystone, projector movement tracking |
| Contact | Vision landmarks, depth regions, movement filtering, nine-point profiles and optional acoustic evidence | Real-world threshold tuning and close-hover discrimination |
| Gestures | Single finger, continuous strokes on API 26+, batched two-hand pinch | Continuous general multitouch, presentation controls and pointer overlays |
| Tests | Synthetic tests, build validation, 25-target lab | Physical accuracy, false positives, battery and end-to-end latency |

The English Android debug build and unsigned iOS release build compiled successfully. The Swift checks use synthetic inputs. The Xcode project has not been built on macOS.
