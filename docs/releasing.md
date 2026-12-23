# Releasing

The listing text is in [store/Listing.md](../store/Listing.md) and the 6.9" screenshots are in
[store/screenshots](../store/screenshots). The privacy manifest,
`apple/GyromagiOS/PrivacyInfo.xcprivacy`, declares no tracking and no collected data.

## A build for the store

1. Raise the build number (`CFBundleVersion` in `apple/project.yml`) and, for a new version,
   `CFBundleShortVersionString`. Regenerate the project.
2. Archive:

   ```bash
   xcodebuild -project apple/Gyromag.xcodeproj -scheme GyromagiOS -configuration Release \
     -destination 'generic/platform=iOS' -archivePath apple/build/Lean.xcarchive \
     -allowProvisioningUpdates archive
   ```

3. Upload with Xcode › Window › Organizer › Distribute App › App Store Connect, or from the
   command line with an export options plist whose `method` is `app-store-connect` and whose
   `destination` is `upload`:

   ```bash
   xcodebuild -exportArchive -archivePath apple/build/Lean.xcarchive \
     -exportOptionsPlist ExportOptions.plist -exportPath apple/build/export \
     -allowProvisioningUpdates
   ```

   Xcode must be signed in to an Apple Account with App Store Connect access for the team.

## Screenshots

Take them on the 6.9" Simulator with a debug build, the status bar set to 9:41, and
`-GyromagDemoQuiet YES` so the Demo caption is hidden:

```bash
xcrun simctl status_bar booted override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl launch booted com.kamaljeetsahoo.gyromag.ios -GyromagIntroSeen YES \
  -GyromagDemoQuiet YES -GyromagDemo live
xcrun simctl io booted screenshot store/screenshots/1-meter.png
```

App Store Connect takes the 6.3" size (1206 × 2622) for iPhone and scales it for the others.
The 6.9" shots have the same shape, so `sips -z 2622 1206` makes the 6.3" set from them.

## The name

The name on the phone is `Words.appName` and `CFBundleDisplayName` in `apple/project.yml`. The
store name, "Lean: G-Force Meter", is set in App Store Connect.
