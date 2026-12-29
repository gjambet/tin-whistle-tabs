#!/usr/bin/env bash
# Verify a signed Android App Bundle against its expected upload-key alias.
set -euo pipefail

bundle="${1:?Usage: verify-release-bundle.sh path/to/bundle.aab}"
: "${ANDROID_UPLOAD_KEYSTORE_PATH:?Missing keystore path}" \
  "${ANDROID_UPLOAD_STORE_PASSWORD:?Missing store password}" \
  "${ANDROID_UPLOAD_KEY_ALIAS:?Missing alias}"
test -s "$bundle"
test -s "$ANDROID_UPLOAD_KEYSTORE_PATH"

# The upload key is normally self-signed. Trust only the supplied keystore;
# strict verification also rejects unsigned entries and unexpected signers.
result="$(LC_ALL=C jarsigner -J-Duser.language=en -J-Duser.country=US \
  -verify -strict -keystore "$ANDROID_UPLOAD_KEYSTORE_PATH" -storetype JKS \
  -storepass:env ANDROID_UPLOAD_STORE_PASSWORD "$bundle" "$ANDROID_UPLOAD_KEY_ALIAS")"
printf '%s\n' "$result"
grep -Fxq 'jar verified.' <<< "$result"
