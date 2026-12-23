#!/bin/bash
# Recreate the reference sheets and side-by-side clips with Xcode on macOS.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -f "$tmp"/{compare,comparison-{light,dark}.{mp4,png},captures}; rmdir "$tmp"' EXIT
xcrun swiftc -suppress-warnings -O tooling/Compare.swift -o "$tmp/compare"
ln -s "$PWD/captures" "$tmp/captures"
(
  cd "$tmp"
  # Each list contains press, release, reverse press, reverse release, tap
  # and a representative point in the leftward drag (seconds).
  ./compare light 1.875,4.50,7.913,9.957,12.648,3.4 1.96,4.895,7.027,9.428,11.427,3.745 15.985,19.095,20.163,22.595,23.493,17.935
  ./compare dark 3.270,5.737,8.92,10.89,13.238,4.56 1.875,4.788,7.002,9.405,11.415,3.645 15.942,19.05,20.065,22.50,23.398,17.889
)
mv "$tmp"/comparison-* .
