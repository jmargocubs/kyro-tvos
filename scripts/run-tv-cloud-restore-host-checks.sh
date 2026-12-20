#!/bin/bash
# Pure tvOS restore-gating/progress foundation checks. No CloudKit or network.
set -euo pipefail
cd "$(dirname "$0")/.."
OUTPUT="$(mktemp -d /private/tmp/kyro-tv-cloud-restore.XXXXXX)"
EXTRA=()
if [[ ${1:-} == --phone-interop ]]; then
  shift
  EXTRA=(-D KYRO_PHONE_INTEROP ../kyro-ios/iosApp/iosApp/Kyro/Sync/KyroDirectSync{CryptoPrimitives,ProtocolV1}.swift)
fi
xcrun swiftc -D KYRO_STANDALONE_TESTS "${EXTRA[@]}" -parse-as-library -Onone -o "$OUTPUT/checks" \
  iosApp/iosApp/tvOS/Sync/TVDirectSyncReceiver.swift \
  iosApp/iosApp/tvOS/Sync/TVCloudRestoreFoundation.swift \
  iosApp/iosApp/tvOS/Sync/TVDirectSyncProtocol.swift \
  iosApp/Tests/TVCloudRestoreFoundationHostChecks.swift
"$OUTPUT/checks" "$@"
