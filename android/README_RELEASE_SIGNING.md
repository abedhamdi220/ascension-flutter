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
uses that upload key. A normal Release task fails when the file is absent. For
an intentional local-only Release-mode preview, pass
`-PallowDebugReleaseSigning=true`; never distribute or upload that artifact.

## Application identity warning

The current Android Gradle `applicationId` and Dart
`Constants.applicationId` are both `com.ascension.app`. The Android `namespace`
and Kotlin source package intentionally remain `com.example.game`; they back
the generated `R` class, relative component names in the manifest, and existing
MethodChannel names. They do not define the Play Store package identity and do
not need to be renamed just to use `com.ascension.app` as the application ID.
Confirm that `com.ascension.app` is the intended, available Play Console ID
before the first public upload; changing it after publication creates a
separate Android application.
