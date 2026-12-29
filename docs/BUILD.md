# Build and sign

## Android

Install JDK 17, Android SDK Platform 36 and Build Tools 35.0.0. Set JAVA_HOME and ANDROID_HOME. Run `build.bat` on Windows or `sh build.sh` from the repository root. The scripts run JVM tests, lint and the debug build, then copy the APK to releases/. The first build downloads dependencies.

Open android/ in Android Studio for development. Use Generate Signed Bundle / APK with your own release key for distribution. Keep the keystore outside the repository. Verify with `apksigner verify --verbose`. Future upgrades require the same signing identity.

## iOS with xtool

Use a Linux host with Swift, xtool and an iOS SDK already configured. From ios/TouchWallCamera run the following commands.

```sh
swift --version
xtool --version
xtool dev build --configuration release --ipa
ls -lh xtool/*.ipa
```

For an Ubuntu build host configured with swiftly, the Windows helper accepts a host argument. Run `./scripts/ios.ps1 -Server ubuntu@YOUR_HOST` from PowerShell. The helper expects /home/ubuntu/touchwall on the host and accepts an optional -IdentityFile path. It uploads the Swift package, runs the portable checks and copies the IPA to Desktop and releases/. Use a dedicated build directory. The helper overwrites the previous local TouchWall.ipa.

The IPA needs a valid provisioning profile and signing identity for installation. Never commit credentials.

## Xcode on macOS

Open ios/TouchWall.xcodeproj, select the TouchWallCamera target and your development team, choose a unique bundle identifier and build for your device. Run `python scripts/xcode.py` only to regenerate project references after adding sources. It replaces the project file.

## Package

With both local artifacts in releases/, run `python scripts/package.py` to create a ZIP and SHA-256 checksums. Review the archive before distribution.
