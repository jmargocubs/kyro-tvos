#!/bin/bash
# Sports Hub broadcast ranking: event accuracy before quality, dedicated feeds before affiliates,
# listed vs measured quality, passive reliability, preferences, duplicates and remembered picks.
# The same checks and ranking file run on kyro/ios and kyro/tvos; their digests must match.
set -euo pipefail
cd "$(dirname "$0")/.."
OUTPUT="$(mktemp -d /private/tmp/kyro-sports-ranking.XXXXXX)"
LIVE=iosApp/iosApp/LiveTV
SPORTS=iosApp/iosApp/Kyro/Sports
# LiveTVModels.swift without the AetherEngine-bound playback controller and session.
awk '
  /^\/\/\/ Live TV playback policy over AetherEngine/ { skip = 1; found++ }
  /^\/\/\/ Auto-hiding player controls\./ { skip = 0; found++ }
  !skip { print }
  END { if (found != 2) { print "trim markers missing" > "/dev/stderr"; exit 1 } }
' "$LIVE/LiveTVModels.swift" > "$OUTPUT/LiveTVModels.swift"
EXTRA=()
for file in "$LIVE"/Archive/LiveTV{ArchiveModels,ArchivePlayback,ProgrammeTimeline}.swift "$LIVE"/LiveTVEventChannel.swift \
            iosApp/iosApp/Shared/AetherAudioSessionOwnership.swift iosApp/iosApp/Shared/KyroLifecycleJournal.swift; do
  [[ -f $file ]] && EXTRA+=("$file")
done
# Build 162's provider "not found" handling exists on kyro/ios only; its check runs where it does.
FLAGS=()
grep -q "enum KyroSportsSourceFailure" "$SPORTS/Playback/KyroSportsPlaybackCoordinator.swift" && FLAGS+=(-D KYRO_SPORTS_SOURCE_404)
xcrun swiftc ${FLAGS[@]+"${FLAGS[@]}"} -D KYRO_STANDALONE_TESTS -D KYRO_SPORTS_RANKING_HOST_TESTS -D KYRO_CHANNEL_HOST_TESTS \
  -parse-as-library -Onone -o "$OUTPUT/ranking" \
  iosApp/Tests/KyroSportsBroadcastRankingHostChecks.swift \
  "$OUTPUT/LiveTVModels.swift" "${EXTRA[@]}" \
  "$LIVE"/EPG/*.swift \
  "$SPORTS"/Playback/KyroSports{PlaybackCoordinator,StreamPresentation}.swift \
  "$SPORTS"/Matching/KyroSports{StreamMatcher,ChannelIndex,BroadcastRanking}.swift \
  "$SPORTS"/Models/KyroSports{Models,DateBrowsing}.swift \
  "$SPORTS"/Providers/KyroSportsProvider.swift "$SPORTS"/LiveNow/KyroSportsLiveNow.swift
"$OUTPUT/ranking"
