# Installation and pairing

1. Transfer the debug APK to the projector by USB drive or a trusted local download. Open it in the file manager and use the official installer if the firmware permits it.
2. Install a signed build on the iPhone. Allow camera and local network access. Microphone access is optional. Keep the app in the foreground in landscape orientation.
3. Connect both devices to a private IPv4 network with client-to-client traffic enabled. Open Diagnostics on the Receiver to check the address and display resolution.
4. Scan the temporary QR code with the Camera app. Verify the requesting IP on the projector and approve it with the remote. For manual pairing, enter the complete IP|SHA-256|token string. Keep it private.
5. Mount the phone and follow the [calibration guide](CALIBRATION.md). Test the built-in lab first.

For external control, enable the TouchWall service voluntarily in the Android Accessibility settings. Return to the Receiver and choose Start in YouTube. Use an already signed-in session. Pause on the iPhone before entering private information. Disconnect on the Receiver to revoke access.
