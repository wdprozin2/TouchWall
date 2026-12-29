# Compatibility

Android uses minSdk 24 and compileSdk/targetSdk 36. The universal APK contains no architecture-specific native libraries. The launcher supports Android and Android TV, with touchscreen and Wi-Fi optional. Test the actual firmware rather than relying on the displayed Android version.

- APIs 24–25 replay the complete path after release.
- APIs 26 and later use continued strokes and gesture callbacks. A completed callback does not establish that a target app accepted a touch.
- External control is limited to YouTube and YouTube TV. Some TV interfaces require the physical D-pad. The lab remains available without Accessibility.
- iOS requires an arm64 device running iOS 16 or later with rear LiDAR and ARKit scene depth. The app must remain in the foreground.

No hardware combination has been certified.
