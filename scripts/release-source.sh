#!/bin/bash
# Build, scan and publish the Corresponding Source archive for a Kyro X release.
#
#   scripts/release-source.sh <release-tag> [--repo owner/name] [--no-upload]
#
# Archives the committed HEAD (the exact source of the IPA) together with the
# pinned Swift package sources and the native subtitle library sources needed
# to rebuild and relink (see scripts/ci/REBUILD-SOURCE.md). Fails if tracked
# files are dirty or if gitleaks finds anything not reviewed in .gitleaksignore.
# Then uploads the archive and its SHA-256 beside the IPA in the GitHub release.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tag=${1:?usage: release-source.sh <release-tag> [--repo owner/name] [--no-upload]}
shift
repo=jmargocubs/Kyro
upload=1
while [ $# -gt 0 ]; do
  case $1 in
    --repo) repo=$2; shift 2 ;;
    --no-upload) upload=0; shift ;;
    *) echo "unknown option: $1" >&2; exit 64 ;;
  esac
done

git -C "$root" diff --quiet HEAD -- || { echo "Commit tracked changes first: the archive must match the IPA source." >&2; exit 1; }

out=$(mktemp -d)
archive=$(uv run --no-project --python ">=3.12" python "$root/scripts/ci/package-release-source.py" "$out" | tail -1)
[ -f "$archive" ] || { echo "packager produced no archive" >&2; exit 1; }

scan=$(mktemp -d)
tar -xzf "$archive" -C "$scan"
app=$(echo "$scan"/*/app)
(cd "$app" && gitleaks dir --no-banner --redact --exit-code 1 \
  --gitleaks-ignore-path "$root/.gitleaksignore" .)
for p in Signing/Local.xcconfig .env '*.p8' '*.p12' '*.mobileprovision' '*.cer'; do
  if find "$app" -name "$(basename "$p")" -print -quit | grep -q .; then
    echo "Refusing: $p is present in the archive" >&2; exit 1
  fi
done

(cd "$(dirname "$archive")" && shasum -a 256 "$(basename "$archive")" > "$(basename "$archive").sha256")
echo "archive: $archive"
cat "$archive.sha256"

if [ "$upload" = 1 ]; then
  gh release upload "$tag" "$archive" "$archive.sha256" -R "$repo" --clobber
  echo "uploaded to https://github.com/$repo/releases/tag/$tag"
  if [[ $tag == kyro-tvos-marquee-v*-build* ]]; then
    bash "$root/scripts/public-tvos/sync.sh" "$tag" --publish
  fi
fi
