# Android release signing

The project keeps debug signing available for local release-mode previews.
A Play Store release must use a private upload keystore; a debug-signed build
must not be uploaded as the production app.

## 1. Create an upload keystore (Windows PowerShell)

Run this from PowerShell. Choose and store the passwords securely; do not
paste them into source files or commit them to version control.

```powershell
keytool -genkey -v -keystore "$env:USERPROFILE\upload-keystore.jks" `
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

## 2. Configure the local properties

1. Copy `android/key.properties.example` to `android/key.properties`.
2. Replace both password placeholders and the alias if you chose another.
3. Set `storeFile` to the actual keystore path. In a Java properties file,
   escape Windows path separators with double backslashes.
4. Keep both `key.properties` and the keystore outside source control.

The repository `.gitignore` and `android/.gitignore` exclude these files.

## 3. Build and verify

```powershell
flutter clean
flutter pub get
flutter build appbundle --release
```

When `android/key.properties` exists and is valid, the Gradle release variant
uses that upload key. If the file is absent, the project retains debug signing
for local testing only. Do not distribute or upload that debug-signed artifact.

## Application identity warning

Before the first public release, confirm the final application ID. The current
Android Gradle application ID and namespace are `com.example.game`, while the
Dart constant `Constants.applicationId` is `com.lifegame.app`. This patch does
not change either identity because changing `applicationId` can make Android
install the app as a different package and can prevent updating an existing
Play Store listing. If the ID is changed, update the namespace, Kotlin package,
MainActivity path, and Dart constant together before publishing.
