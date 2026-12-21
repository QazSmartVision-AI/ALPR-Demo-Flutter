<div align="center">

<img src="https://github.com/user-attachments/assets/68c41b0f-2298-420b-b847-31165faaa502" alt="QazSmartVision.AI" width="480">

# Vehicle Recognition SDK — Flutter sample

**Vehicle and license plate recognition for Flutter, on Android and iOS.**<br>
Everything runs on the device, with no network connection.

![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter&logoColor=white)
![Android 7.0+](https://img.shields.io/badge/Android-7.0%2B%20(API%2024)-3DDC84?logo=android&logoColor=white)
![iOS 16+](https://img.shields.io/badge/iOS-16%2B-000000?logo=apple&logoColor=white)
![On-device](https://img.shields.io/badge/runs-100%25%20on--device-success)

[Sample app](#sample-app) · [Flutter plugin](#flutter-plugin) · [Requirements](#requirements) · [Build and run](#build-and-run) · [Licenses](#licenses)

</div>

## Sample app

This repository contains the Vehicle Recognition SDK as a Flutter plugin (`qsvalpr`, which wraps the Android AAR and the iOS XCFramework) and one sample app, **ALPR Demo** (`alpr_demo`). Use the live camera or choose a photo to detect vehicles and read license plates.

<p align="center">
  <a href="https://github.com/user-attachments/assets/62a6afdd-3490-4a59-b95b-03ffbf43e574"><img src="https://github.com/user-attachments/assets/62a6afdd-3490-4a59-b95b-03ffbf43e574" width="640" alt="Live Camera mode detecting vehicles and reading license plates in highway traffic"></a><br>
  <em>Recorded in the sample app’s Live Camera mode.</em>
</p>

<p align="center">
  <a href="https://github.com/user-attachments/assets/3ea1dfca-6fab-4c61-8358-170954630c66"><img src="https://github.com/user-attachments/assets/3ea1dfca-6fab-4c61-8358-170954630c66" width="24%" alt="ALPR Demo home screen with live camera and gallery options"></a>
  <a href="https://github.com/user-attachments/assets/7126ef1e-97a5-4157-a2dd-5fd7d959c130"><img src="https://github.com/user-attachments/assets/7126ef1e-97a5-4157-a2dd-5fd7d959c130" width="24%" alt="Gallery result showing three vehicles and plate 7497"></a>
  <a href="https://github.com/user-attachments/assets/639e7b2e-a6b6-441c-80f9-9356434dc7e5"><img src="https://github.com/user-attachments/assets/639e7b2e-a6b6-441c-80f9-9356434dc7e5" width="24%" alt="Vehicle and plate settings with confidence thresholds"></a>
  <a href="https://github.com/user-attachments/assets/bbc2896d-34e2-47ff-9ee7-43f50241f29e"><img src="https://github.com/user-attachments/assets/bbc2896d-34e2-47ff-9ee7-43f50241f29e" width="24%" alt="Quickstart guide with Swift integration code"></a><br>
  <em>The sample app’s Home, Gallery, Settings, and Quickstart screens.</em>
</p>

```text
ALPR-Demo-Flutter/
├── qsvalpr/      Vehicle Recognition SDK plugin: Dart API, Android AAR, iOS XCFramework
└── alpr_demo/    ALPR Demo app (uses qsvalpr)
```

- **Live camera:** the back camera, in the same layout as the iOS sample. Boxes and plate text are drawn over the preview.
- **Gallery:** pick a photo; the annotated image and the results are shown.
- **Settings:** which vehicle and plate details to read, and the thresholds.
- **Quickstart:** the steps to add the plugin and read a first result.

## Flutter plugin

`qsvalpr` is the same Vehicle Recognition SDK as the native Android and iOS libraries, packaged as a Flutter plugin. It uses the same models, the same licence and the same results. Only the calls are different: Dart instead of Kotlin or Swift. For the options, thresholds, regions and results, see the [SDK README](https://github.com/QazSmartVision-AI/ALPR-SDK-Android-iOS#readme).

### Add the plugin

Add `qsvalpr` to your `pubspec.yaml`, with a path to the plugin folder:

```yaml
dependencies:
  qsvalpr:
    path: ../qsvalpr
```

Then run `flutter pub get`. The Android library and the iOS framework are included in the plugin.

### Platform setup

- **Android:** minimum SDK 24 (Android 7.0). For the live camera, add the camera permission to your `AndroidManifest.xml`:

  ```xml
  <uses-permission android:name="android.permission.CAMERA" />
  ```

- **iOS:** minimum deployment target 16.0. For the live camera, add a camera usage description to `Info.plist`:

  ```xml
  <key>NSCameraUsageDescription</key>
  <string>The camera reads vehicles and license plates in live view.</string>
  ```

### Use it

Create one `Alpr`, keep it, and call it off the UI thread (the plugin already runs recognition in the background):

```dart
import 'package:qsvalpr/qsvalpr.dart';

final alpr = await Alpr.create(license: 'QSVL1.…');   // checked here; throws AlprLicenseException if not valid

final result = await alpr.recognize(
  photoBytes,                                        // JPEG or PNG bytes
  options: const AlprOptions(color: true, makeModel: true, plateScope: PlateScope.inVehicle),
  thresholds: const AlprThresholds(score: 0.5, minRecognitionScore: 0.1),
);

for (final vehicle in result.vehicles) {
  print('${vehicle.bounds} ${vehicle.makeModel?.label ?? 'Vehicle'}');
}
for (final plate in result.plates) {
  print('${plate.text} ${plate.country ?? '-'} ${(plate.recognitionScore * 100).round()}%');
}

await alpr.close();                                  // when you no longer need the engine
```

To read only part of the image, pass a region. Its values are fractions (0 to 1) of the width and height:

```dart
final part = await alpr.recognize(photoBytes, region: const AlprRegion(left: 0.2, top: 0.4, right: 0.8, bottom: 1.0));
```

### Live camera frames

For a camera stream, send one frame at a time with `recognizeFrame`. On Android the plugin passes the YUV planes to the SDK, which converts them natively, so no bitmap is made. The frame format is `bgra8888` on iOS and `yuv420` on Android, which is what the `camera` package delivers with `ImageFormatGroup`:

```dart
final controller = CameraController(
  camera,
  ResolutionPreset.high,
  imageFormatGroup: Platform.isIOS ? ImageFormatGroup.bgra8888 : ImageFormatGroup.yuv420,
);
// ... after controller.initialize():
await controller.startImageStream((frame) async {
  final result = await alpr.recognizeFrame(
    format: Platform.isIOS ? 'bgra8888' : 'yuv420',
    width: frame.width,
    height: frame.height,
    planes: [
      for (final p in frame.planes)
        AlprPlane(bytes: p.bytes, bytesPerRow: p.bytesPerRow, bytesPerPixel: p.bytesPerPixel ?? 1),
    ],
    rotation: 0,   // 0, 90, 180 or 270: turns the frame upright. Use the sensor orientation on Android.
    mirror: false,  // true for a mirrored (front) camera
  );
  // Use result.vehicles and result.plates. Boxes are in the upright frame's pixels.
});
```

Send the next frame only when the previous result is back, so the boxes stay current. The sample app's live screen does this.

### Errors

- `AlprLicenseException`: the licence is missing, is for another application ID or bundle identifier, or has expired. The message says which.
- `AlprException`: another failure from the engine, such as an image that cannot be read.
- `ArgumentError`: the engine rejected an argument, such as a region with no area. Thresholds and regions are also checked when you create them; a value outside its range fails an assertion in debug builds.

## Requirements

**Android**

- Flutter 3.50 or later, with Android Studio, JDK 17 and an Android SDK
- An Android 7.0 (API 24) or later device or emulator. The emulator's camera shows a test scene, so test the live camera on a device.

**iOS**

- Flutter 3.50 or later, with Xcode 16 or later
- An iPhone or iPad with iOS 16 or later. The iOS Simulator has no camera, so test the live camera on a device.

## Build and run

1. Clone the repository. Get the packages for the sample app:

   ```sh
   cd alpr_demo
   flutter pub get
   ```

2. Run on a device or simulator:

   ```sh
   flutter run
   ```

From a terminal, build the apps:

```sh
flutter build apk --debug
flutter build ios --simulator --debug --no-codesign
```

For an iPhone, open `alpr_demo/ios/Runner.xcworkspace` in Xcode and set your signing team under **Signing & Capabilities**.

## Licenses

The SDK needs a license to run. Get a license for your app (below), then pass it to `Alpr.create(license:)` as a string that starts with `QSVL1.`. On Android the license is for your app's application ID; on iOS it is for your app's bundle identifier. The sample apps include a development license for their identifiers (`ai.qazsmartvision.alpr.demo` on Android, `ai.qazsmartvision.alpr.demo.ios` on iOS), so they run as soon as you build them.

**Free 30-day trial (self-service).** Sign up at [lic.qazsmartvision.com](https://lic.qazsmartvision.com/) with your company name and work email. The sign-in code arrives by email. Then:

1. Choose **ALPR SDK**, and **Android** or **iOS**.
2. Enter your application ID or bundle identifier, for example `com.yourcompany.yourapp`. You can enter several, one per line or separated by commas, or a prefix ending in `.*` to cover every ID under it.
3. Click **Generate trial license**. The key appears in a dialog. Copy it, and it stays under **License history**. Download the `.txt` file if you prefer.

**Perpetual license (paid).** For a license with no expiry date, or for longer terms, email [info@qazsmartvision.com](mailto:info@qazsmartvision.com) with your company, the platforms you need, and your application IDs or bundle identifiers. Our team issues the license after payment.

## Support

Questions about the SDK, licenses or the samples: [info@qazsmartvision.com](mailto:info@qazsmartvision.com).
