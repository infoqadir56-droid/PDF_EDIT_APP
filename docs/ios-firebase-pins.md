# iOS Firebase dependency inventory

The current `pubspec.lock` contains the following FlutterFire packages.

| Package | Locked version |
| --- | --- |
| `firebase_core` | `5.1.0` |
| `firebase_auth` | `7.0.1` |
| `firebase_app_check` | `0.5.1` |
| `firebase_ai` | `5.1.0` |

The installed `firebase_core` CocoaPods helper declares Apple SDK `12.19.3`.
The `firebase_auth` podspec uses that shared version for `Firebase/Auth`.
The `firebase_ai` podspec does not declare a separate Firebase SDK version.

The project now pins the FlutterFire BoM 4.20.0 set for the CocoaPods
fallback. That BoM lists Apple SDK 12.19.0, which matches the published
FirebaseAppCheck pod version. The iOS simulator workflow defaults to SPM off.

| Package | Pin |
| --- | --- |
| `firebase_core` | `4.15.0` |
| `firebase_auth` | `6.7.0` |
| `firebase_app_check` | `0.4.8` |
| `firebase_ai` | `4.0.0` |

Sources are the FlutterFire BoM 4.20.0 in
https://github.com/firebase/flutterfire/blob/main/VERSIONS.md and
https://www.cocoapods.org/pods/FirebaseAppCheck .
Dependency resolution, Android compatibility and the iOS build remain
unverified until CI runs. The lockfile still needs regeneration with
`flutter pub get` and committing after resolution.
