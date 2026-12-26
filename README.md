# Shopping List

Shopping List keeps one shopping list on your Android phone. Tick items off, undo a tick and add new ones from the home-screen widget, without opening the app. It works offline, needs no account and asks for no Android permissions.

<p>
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/2.png" width="240" alt="The shopping list in light mode, with six items left and two ticked items struck through under Done">
  <img src="docs/widget.gif" width="240" alt="Using the widget: Milk is ticked, the tick is undone, then Tea is added from the home screen">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/4.png" width="240" alt="The same shopping list in dark mode">
</p>

## Features

- Add, tick, edit, reorder and remove items. Touch and hold an item to edit it, swipe it left to remove it.
- Paste a list to add one item per line.
- Ticked items move to a Done section. Ticks and removals can be undone.
- Share the list as text with ticked and unticked boxes.
- Choose from six colours and a light or dark look, or let it follow your phone.
- Use a resizable home-screen widget. Tick an item to hide it. The arrow at the top brings back up to three recent ticks. The widget has the same light or dark look as the app.
- The widget's plus button opens a small add field over the home screen without opening the app. On Android 7.1 or later, touch and hold the app icon for the same shortcut.

<p>
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/3.png" width="240" alt="The add field opened from the widget, with Tea typed, above the keyboard and over the home screen">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/5.png" width="240" alt="The appearance sheet with auto, light and dark modes and six colours">
</p>

## Install

Download an APK from the [latest release](https://github.com/sw-aka/shopping-list/releases/latest). It needs Android 7.0 or later.

| File name ends with | Choose it for |
| --- | --- |
| `arm64-v8a.apk` | Most phones and tablets |
| `universal.apk` | Any supported device. Use it if you are unsure. It is a larger download |
| `armeabi-v7a.apk` | Older 32-bit phones |
| `x86_64.apk` | Emulators and some Chromebooks |

1. Open the release page on your phone and download the APK.
2. Open the downloaded file. If Android asks, allow your browser or file manager to install apps from this source.
3. Tap Install.

To add the widget, touch and hold an empty part of the home screen, open the widget list and choose Shopping List.

### Updating

Version 0.2.0 has a new signing key, so Android cannot install it over 0.1.0 or 0.1.1. To keep your list, share it as text to a notes app first. Then uninstall the old version, install the new one and paste the list into it. Ticked items come back unticked. Later versions update normally.

The app does not check for updates. Install a newer APK over the old one and your list is kept. Stay with the same kind of APK. You can move from the universal APK to a smaller one, but moving back means uninstalling first, which deletes your list.

### Obtainium

[Obtainium](https://github.com/ImranR98/Obtainium) can install the app and tell you about new releases.

1. In Obtainium, open Add app.
2. Enter `https://github.com/sw-aka/shopping-list` as the app source URL.
3. To always get the same kind of APK, enter `arm64-v8a` (or another ending from the table) under "Filter links by regex".
4. Tap Add, then install the app from its page.

### Uninstalling

Uninstall it like any other app. This deletes the list from the device.

## Privacy

The app requests no Android system permissions, so it has no internet access. It has no accounts, ads or tracking. The app never sends your list anywhere unless you share it. If backup is turned on in Android, Android may include the list in the device backup.

## Building

The Flutter version used for releases is set in [build-apk.yml](.github/workflows/build-apk.yml). You also need JDK 17 and the Android SDK.

```sh
flutter pub get
flutter analyze
flutter build apk --release
```

The release APK is unsigned unless you set a signing key, and Android does not install unsigned APKs. To try the app on a connected device, use `flutter run`.

## Licence

GNU Affero General Public License v3.0. See [LICENSE](LICENSE).
