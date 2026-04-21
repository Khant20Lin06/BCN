# GitHub Actions APK Build Setup

This repo already includes:

- CI checks: [flutter_ci.yml](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/.github/workflows/flutter_ci.yml)
- APK build and release workflow: [flutter_apk_build.yml](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/.github/workflows/flutter_apk_build.yml)
- Optional Android signing support: [build.gradle.kts](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/android/app/build.gradle.kts)

## What You Need To Prepare

- one Android keystore file, for example `release-keystore.jks`
- the keystore password
- the key alias
- the key password

If you do not have a keystore yet, create one first. The workflow can build without signing secrets, but that APK is not the final signed release you should distribute.

If you forgot the old keystore password, do not keep guessing. Create a new release keystore and use that instead.

## 0. Create A Fresh Release Keystore

Use the helper script:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\create_android_release_keystore.ps1 `
  -OutputPath ".\android\app\release-keystore.jks" `
  -KeyAlias "release" `
  -StorePassword "your_store_password" `
  -KeyPassword "your_key_password"
```

This creates a new release keystore in the project and prints the alias it used.

## 1. Convert The Keystore To Base64

Use the helper script:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\export_android_keystore_secret.ps1 `
  -KeystorePath "C:\path\to\release-keystore.jks" `
  -KeyAlias "your_alias" `
  -StorePassword "your_store_password" `
  -KeyPassword "your_key_password" `
  -OutputFile ".\android_secrets.txt"
```

This now validates the keystore path, alias, and password before writing the secrets file. If the password is wrong, the script stops instead of creating misleading placeholder output.

If you only want the base64 string:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\release-keystore.jks")) | Set-Clipboard
```

## 2. Add GitHub Repository Secrets

Open the GitHub repo, then:

1. Go to `Settings`
2. Go to `Secrets and variables`
3. Go to `Actions`
4. Click `New repository secret`

Add these four secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

## 3. Run The Workflow

Manual run:

1. Open the repo on GitHub
2. Open `Actions`
3. Select `Flutter APK Build`
4. Click `Run workflow`

Automatic runs:

- push to `main`
- push to `master`
- push a tag like `v0.2.8`

## 4. Get The APK

After the workflow finishes:

- open the workflow run
- download artifact: `app-release-apk`

If the run was triggered by a tag like `v0.2.8`, the APK is also attached to the GitHub Release.

## 5. Notes

- Do not commit `android/key.properties`
- Do not commit `android/app/release-keystore.jks`
- Those files are already ignored in [.gitignore](c:/Users/Admin/OneDrive/Desktop/Project/mobile%20pos/.gitignore)

## 6. Recommended First Test

1. Add the four secrets
2. Run `Flutter APK Build` manually
3. Download the artifact APK
4. Install on one Android device
5. If successful, start using tags such as `v0.2.8` for release publishing
