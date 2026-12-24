#!/usr/bin/env bash
# Validate the staged package in a disposable copy. Never upload anything.
set -euo pipefail
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/glass-check.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
git checkout-index --all --prefix="$scratch/"
cd "$scratch/liquid_glass_controls"

# Keep the publication guard in the repository. Only the dry run needs it removed.
grep -qx 'publish_to: none' pubspec.yaml
sed '/^publish_to: none$/d' pubspec.yaml > "$scratch/pubspec.yaml"
mv "$scratch/pubspec.yaml" pubspec.yaml
flutter pub get
dart pub publish --dry-run 2>&1 | tee "$scratch/archive.txt"
if grep -Ei '\.(jpe?g|apk|ipa|zip|aab|p12|jks|mobileprovision)|local\.properties|key\.properties' "$scratch/archive.txt"; then
  echo 'Unexpected private asset, build output or signing file in package.' >&2
  exit 1
fi
for file in glass.frag switch.frag slider.frag Package.swift liquid_glass_controls.podspec PrivacyInfo.xcprivacy gallery_artwork.dart FLUTTER_LICENSE LICENSE; do
  grep -Fq "$file (" "$scratch/archive.txt" || { echo "Missing $file" >&2; exit 1; }
done

# Recreate the published gallery without the private comparison photos.
mkdir "$scratch/photos"
for photo in example/assets/*.jpg; do
  if [[ -f "$photo" ]]; then mv "$photo" "$scratch/photos/"; fi
done
(cd example && flutter pub get)
dart format --output=none --set-exit-if-changed lib test example/lib example/test example/tool
flutter analyze --no-pub
flutter test --no-pub -r expanded
(cd example && flutter test --no-pub -r expanded)
