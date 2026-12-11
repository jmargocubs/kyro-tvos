#!/bin/bash
# Called by the tvOS release-source lane after the matching source upload.
# Uses the maintainer's existing GitHub login; never grants public CI access
# to the private project. The public history always advances by fast-forward.
set -euo pipefail
cd "$(dirname "$0")/../.."
release=${1:?usage: sync.sh release-tag [--publish]}
mode=${2:---check}
[[ $# -le 2 && ( $mode == --publish || $mode == --check ) ]]
[[ $release =~ ^kyro-tvos-marquee-v[0-9]+\.[0-9]+\.[0-9]+-build[1-9][0-9]*$ ]]
git diff --quiet HEAD -- || { echo "Commit the reviewed release source first." >&2; exit 1; }
repo=jmargocubs/kyro-x-tvos
scratch=$(mktemp -d)
snapshot=$scratch/snapshot
mkdir "$snapshot"
python3 scripts/public-tvos/export.py HEAD "$release" "$snapshot"

(cd "$snapshot" && gitleaks dir --no-banner --redact --gitleaks-ignore-path .gitleaksignore .)
if rg --pcre2 -l --hidden -g '!.gitleaksignore' '/Users/(?!alice/|person/)[^/[:space:]]+/|@[^[:space:]]*MacBook[^[:space:]]*\.local' "$snapshot"; then
  echo "Refusing paths containing local user information; review the listed files." >&2
  exit 1
fi
(cd "$snapshot" && xcodegen generate --spec iosApp/project.yml --project iosApp)
git -C "$snapshot" init -q -b main
public_git() { git -C "$snapshot" "$@"; }
if [[ $mode == --publish ]]; then
  gh repo view "$repo" --json isPrivate,isFork --jq '(.isPrivate or .isFork) | not' | grep -qx true
  public_git remote add origin "https://github.com/$repo.git"
  public_git fetch --no-tags origin
  if public_git show-ref --verify --quiet refs/remotes/origin/main; then
    public_git update-ref refs/heads/main refs/remotes/origin/main
    public_git read-tree HEAD
  fi
fi
if public_git show HEAD:SOURCE.json > "$scratch/previous.json" 2>/dev/null; then
  previous=$(jq -er .release_tag "$scratch/previous.json")
  [[ $previous =~ ^kyro-tvos-marquee-v[0-9]+\.[0-9]+\.[0-9]+-build[1-9][0-9]*$ ]]
  if (( ${previous##*-build} > ${release##*-build} )); then
    echo "Refusing to replace the public snapshot with an older build." >&2
    exit 1
  fi
fi
public_git add -A
if public_git diff --cached --quiet; then
  echo "Public snapshot already matches $release."
  exit 0
fi
name='Kyro X Maintainers'
email='328045364+jmargocubs@users.noreply.github.com'
GIT_AUTHOR_NAME=$name GIT_COMMITTER_NAME=$name GIT_AUTHOR_EMAIL=$email GIT_COMMITTER_EMAIL=$email \
  public_git -c commit.gpgsign=false commit -qm "Publish Kyro X tvOS source for $release"
test "$(public_git log -1 --format='%ae %ce')" = "$email $email"
(cd "$snapshot" && uv run --no-project --python ">=3.12" python scripts/ci/package-release-source.test.py)
echo "Verified export: $snapshot"
[[ $mode == --publish ]] || exit 0
public_git push origin main
echo "Public snapshot: https://github.com/$repo/commit/$(public_git rev-parse HEAD)"
