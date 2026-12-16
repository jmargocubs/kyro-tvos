#!/bin/bash
# Standalone EPG programme -> catalog resolver checks. No simulator, no network.
set -euo pipefail
cd "$(dirname "$0")/.."
OUTPUT="$(mktemp -d /private/tmp/kyro-tv-program-identity.XXXXXX)"
xcrun swiftc -D KYRO_STANDALONE_TESTS -parse-as-library -Onone -o "$OUTPUT/checks" \
  iosApp/Tests/KyroTVProgramIdentityHostChecks.swift iosApp/iosApp/tvOS/Components/TVProgramIdentityResolver.swift
"$OUTPUT/checks"
