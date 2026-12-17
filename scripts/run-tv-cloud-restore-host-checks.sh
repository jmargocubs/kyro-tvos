#!/bin/bash
# Pure tvOS restore-gating/progress foundation checks. No CloudKit or network.
set -euo pipefail
cd "$(dirname "$0")/.."
OUTPUT="$(mktemp -d /private/tmp/kyro-tv-cloud-restore.XXXXXX)"
xcrun swiftc -D KYRO_STANDALONE_TESTS -parse-as-library -Onone -o "$OUTPUT/checks" \
  iosApp/iosApp/tvOS/Sync/TVCloudRestoreFoundation.swift \
  iosApp/Tests/TVCloudRestoreFoundationHostChecks.swift
"$OUTPUT/checks"
