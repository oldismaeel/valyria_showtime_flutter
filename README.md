Valyria Showtime
Fixes
Build: `abc_*` resource errors
AppCompat's internal files had been copied into `android/app/src/main/res`. Delete the copied `abc_*` files (back up first), then run:
```powershell
flutter clean
flutter pub get
flutter run
```
App name
Android: `android:label` in `android/app/src/main/AndroidManifest.xml`
iOS: `CFBundleDisplayName` in `ios/Runner/Info.plist`
Startup crash ("deactivated widget's ancestor")
Keep `initState` synchronous and create the `TabController` first.
Check `mounted` after every `await`, before `setState` or `context`.
Run one-time work (connectivity, permissions) from `initState`, not `build`.
Adding a new server
Server URLs are constants in `lib/main.dart`, for example `MEDIA_URL`, `SEASON_URL` and `EPISODE_URL`.
Add the new base URL, using `https` and a trailing slash:
```dart
   const NEW_SERVER_URL = "https://example.com/Movie/";
   ```
Use it where the app builds the link (replace `id` with your value):
```dart
   final url = Uri.parse('$NEW_SERVER_URL$id');
   ```
Add it to your server picker, if the app has one.
Test a movie, a season and an episode, as far as the server supports them.
OTA updates (GitHub Releases)
Repository: `oldismaeel/valyria_showtime_flutter` (public).
The app checks the latest release, then opens the download in a browser.
Publish a release
Raise the version in `pubspec.yaml`, for example `1.2.0+5`.
Build with the same signing key as the installed app:
```powershell
   flutter build apk --release
   ```
Create a GitHub release tagged `v1.2.0`. It must not be a draft or pre-release.
Attach `build/app/outputs/flutter-apk/app-release.apk` without renaming it.
Write the release notes. They appear in the update popup.
App setup
Call `checkForUpdates(context)` after the first frame.
Download link:
`https://github.com/oldismaeel/valyria_showtime_flutter/releases/latest/download/app-release.apk`
Default-browser opening uses the `valyria/browser` channel in `MainActivity.kt` (Android only).
Test
Install an older version, publish a newer release, and open the app. The popup should appear and the APK should download and install over the old app.
Known issue
GitHub asked for sign-in on one phone when opening the release page. If the direct APK link does the same, host the APK elsewhere and change `_releaseUrl`.
