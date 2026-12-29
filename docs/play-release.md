# Google Play release build

The debug APK pipeline remains unchanged for direct installation. Play releases use
a separate, manually dispatched workflow that builds a signed Android App Bundle
from an existing version tag on master. It does not publish to Google Play.

## One-time setup (repository owner)

1. Create a dedicated upload-key keystore on a trusted machine, outside the
   repository. Use strong passwords (enter them at the prompts):

   ```sh
   keytool -genkeypair -v -storetype JKS -keystore tin-whistle-upload.jks \
     -alias tin-whistle-upload -keyalg RSA -keysize 2048 -validity 10000
   ```

   Back up the keystore and credentials securely and separately. Never commit or
   share the private key. Google Play App Signing manages the distribution key;
   this key is only used to authenticate uploads.

2. In GitHub Settings → Environments, create `play-release`. Restrict deployment
   to the master branch and enable required reviewer approval where available.
   Add these environment secrets (not repository files):

   | Secret | Value |
   | --- | --- |
   | `ANDROID_UPLOAD_KEYSTORE_BASE64` | Base64-encoded JKS file |
   | `ANDROID_UPLOAD_STORE_PASSWORD` | Keystore password |
   | `ANDROID_UPLOAD_KEY_ALIAS` | Key alias (e.g. tin-whistle-upload) |
   | `ANDROID_UPLOAD_KEY_PASSWORD` | Key password |

   Generate the base64 value locally (GNU/Linux: `base64 -w0 tin-whistle-upload.jks`).
   Transfer it directly to the GitHub secret field, not to logs or source control.
   The workflow decodes the keystore into a private temporary directory and
   removes it after signing. The PR workflow uses a disposable, unregistered key.

3. In Play Console create the app with package `me.guillaume.tin_whistle_tabs`.
   Confirm this permanent identity and enroll in Play App Signing. For a new app,
   the first signed bundle establishes the upload key; follow the Console prompts.
   If a different upload key is already registered, use that key instead of
   creating another. Record the upload certificate fingerprint and verify it in the
   Console. Keep the signing credentials and recovery information outside Git.

## Build a release candidate

1. Merge changes into master and wait for the debug APK workflow to create the
   next version tag and GitHub prerelease (the first tag must include this workflow
   and Gradle signing configuration).
2. In Actions → Build signed Play release, choose Run workflow on master and
   enter the exact tag (e.g. `v1.9.28`).
3. Approve the protected environment if configured. The workflow validates the tag
   and version, builds `bundleRelease` with Java 17 and checks the JAR signature
   against the expected upload-key alias before any artifact is retained.
4. Download the signed AAB artifact, containing the bundle, SHA-256 checksum and
   source tag/commit/version metadata. Verify the checksum using
   `sha256sum -c SHA256SUMS`. Preserve the exact artifact and metadata in a secure
   release archive before the Actions retention period expires.
5. Upload the AAB to the Play Console internal testing track. Confirm the package,
   versionCode and upload certificate. Test install and core functionality.
   Only promote to subsequent tracks after the applicable checks and approvals.

The versionCode must be greater than any previously uploaded versionCode. Do not
reuse a versionCode for a different bundle; create a new source tag for fixes.
The existing GitHub prerelease is immutable and is not modified by the Play build.

## Local validation

Without any upload signing variables, normal debug builds remain unchanged and
release bundles are unsigned. If any of the four signing variables are provided,
all must be provided. A release must never be uploaded without successful
signature verification. The release workflow enforces this explicitly.

Run `bash gradlew bundleRelease --no-daemon` from `Irish_Whistle` with the
four signing environment variables set (the keystore path must be absolute).
Then from the repository root run:

```sh
bash scripts/verify-release-bundle.sh \
  Irish_Whistle/app/build/outputs/bundle/release/app-release.aab
```

Production upload, store listing, compliance declarations and closed testing are
separate release gates.
