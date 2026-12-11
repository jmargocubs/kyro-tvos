#!/usr/bin/env python3
"""Export reviewed, committed Kyro X tvOS inputs, not the private Git history."""

import argparse
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
import tarfile

ROOT = Path(__file__).resolve().parents[2]
TEMPLATES = "scripts/public-tvos"
SHARED = "iosApp/iosApp/"
EXACT = {
    "LICENSE", "APPSTORE-EXCEPTION.md", "TRADEMARK.md", "THIRD_PARTY_NOTICES.md",
    ".gitleaksignore", "iosApp/project.yml", "iosApp/SiloTV.entitlements",
    "iosApp/SiloTV.personal.entitlements", "iosApp/Signing/SiloTV.xcconfig",
    "iosApp/Signing/SiloTVTopShelf.xcconfig", "iosApp/Signing/MarqueeTV.entitlements",
    "iosApp/Silo.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved",
    "scripts/verify-marquee-tv.py", "scripts/run-marquee-radio-social-host-checks.sh",
    "scripts/run-sports-broadcast-ranking-host-checks.sh", "scripts/run-tv-performance-host-bench.sh",
    "scripts/ci/REBUILD-SOURCE.md", "scripts/ci/package-release-source.py",
    "scripts/ci/package-release-source.test.py", "scripts/ci/swift-libass-sources.json",
}
PREFIXES = (SHARED, "iosApp/Resources/", "iosApp/Tests/", "iosApp/TVUITests/", "iosApp/TopShelf/")
DOCS = {
    "README.md": "README.md", "ROADMAP.md": "ROADMAP.md", "gitignore": ".gitignore",
    "build.sh": "scripts/build-tvos.sh", "relink-check.sh": "scripts/check-tvos-relink.sh",
    "verify.yml": ".github/workflows/verify-tvos.yml",
}
# These upstream paths have legacy iOS names but contain code compiled in SiloTV.
TV_SHARED_LEGACY = {f"{SHARED}iOSApp.swift", f"{SHARED}Control/iOS/NowPlayingBarStyle.swift"}


def destination(name):
    if name.startswith(f"{TEMPLATES}/"):
        return DOCS.get(name.removeprefix(f"{TEMPLATES}/"))
    if name in EXACT:
        return name
    if not name.startswith(PREFIXES):
        return None
    if name in TV_SHARED_LEGACY:
        return name
    parts = PurePosixPath(name).parts
    if any(part.lower() in {"ios", "macos"} for part in parts[2:-1]):
        return None
    if name == f"{SHARED}Info.plist":
        return None
    if name.startswith(f"{SHARED}Kyro/") and parts[3] not in {"Radio", "Social", "Sports"}:
        return None
    if name.endswith((".entitlements", ".xcconfig")) and name not in {
        "iosApp/TopShelf/TopShelf.entitlements", "iosApp/TopShelf/TopShelf.personal.entitlements",
    }:
        return None
    return name


def forbidden(path):
    return (any(p.lower().startswith(".env") or p.lower() == "local.xcconfig"
                for p in path.parts)
            or path.suffix.lower() in {".p8", ".p12", ".cer", ".mobileprovision", ".pem", ".key", ".ipa"})


def export(revision, release, output):
    if not re.fullmatch(r"kyro-tvos-marquee-v[0-9]+\.[0-9]+\.[0-9]+-build[1-9][0-9]*", release):
        raise ValueError("Expected a Kyro X tvOS release tag")
    revision = subprocess.check_output(
        ["git", "rev-parse", "--verify", f"{revision}^{{commit}}"], cwd=ROOT, text=True
    ).strip()
    if next(output.iterdir(), None) is not None:
        raise ValueError("Export requires an empty destination")
    process = subprocess.Popen(["git", "archive", revision, "--", "iosApp", "scripts",
                                *sorted(p for p in EXACT if "/" not in p)],
                               cwd=ROOT, stdout=subprocess.PIPE)
    try:
        with tarfile.open(fileobj=process.stdout, mode="r|") as archive:
            for entry in archive:
                if entry.isdir():
                    continue
                dest = destination(entry.name)
                if dest is None:
                    continue
                relative = PurePosixPath(dest)
                if relative.is_absolute() or ".." in relative.parts or forbidden(relative) or not entry.isfile():
                    raise ValueError(f"Refusing unexpected public member: {dest}")
                file = output / relative
                file.parent.mkdir(parents=True, exist_ok=True)
                with file.open("xb") as handle:
                    shutil.copyfileobj(archive.extractfile(entry), handle)
                file.chmod(0o755 if entry.mode & 0o111 else 0o644)
    finally:
        process.stdout.close()
        result = process.wait()
    if result:
        raise ValueError("git archive failed")
    spec = output / "iosApp/project.yml"
    subprocess.run(["yq", "-i",
                    ".targets |= with_entries(select(.value.platform == \"tvOS\"))"
                    " | .schemes |= with_entries(select(.key == \"SiloTV\"))"
                    " | del(.options.deploymentTarget.iOS, .options.deploymentTarget.macOS)"
                    " | del(.settings.base.\"EXCLUDED_ARCHS[sdk=iphonesimulator*]\")",
                    str(spec)], check=True)
    (output / "SOURCE.json").write_text(json.dumps(
        {"platform": "tvOS", "source_revision": revision, "release_tag": release}, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision")
    parser.add_argument("release")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    export(args.revision, args.release, args.output.resolve())
