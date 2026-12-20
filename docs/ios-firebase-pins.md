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

No fallback package versions have been selected. The complete set needs
verification against published pod specs and FlutterFire compatibility constraints.
`pubspec.yaml` and `pubspec.lock` remain unchanged.
