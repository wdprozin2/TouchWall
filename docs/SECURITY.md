# Security and privacy

Use a trusted private network. Keep TCP port 9443 off the public internet. The Receiver listens on available interfaces and checks client addresses. A private address alone does not authenticate a device.

The Android Keystore holds the server key. The QR code conveys a SHA-256 certificate fingerprint and a random single-use token valid for 120 seconds. The iPhone checks the certificate in its dedicated session. Verify the requesting IP before approving. Five failures require a new pairing token. A rotating ticket in Keychain permits a short reconnect window. Disconnect on the Receiver to revoke access.

The Android service receives window changes without retrieving window content. Package, activity and lock-screen checks cannot identify every sensitive view within a single activity. Pause before signing in, granting permissions, making purchases or entering personal data. Use only the built-in lab if you cannot guarantee this.

Stop control from the iPhone or the Receiver notification. Disable the Accessibility service in system settings to remove its privileges. An accepted gesture may already have taken effect.

Camera frames and optional audio samples are processed locally in memory. Calibration profiles and preferences stay on the device. This prototype has not undergone a security audit.
