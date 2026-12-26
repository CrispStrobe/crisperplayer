#!/usr/bin/env python3
"""Record the licenses of the Android app's Maven runtime libraries.

Flutter's Dart inventory does not cover what Gradle adds to the APK: AndroidX,
Media3, Kotlin and other plugins' Maven dependencies. This script resolves the
app's release runtime classpath with Gradle, reads each artifact's declared
licenses from its POM (following parent POMs), and maps them to SPDX.

Run it from the repository root after `flutter pub get` (a release build is
not required). With --enforce it fails when an artifact's license is unknown
or GPL-family; --report only writes the evidence.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

REPOSITORIES = (
    "https://dl.google.com/dl/android/maven2",
    "https://repo.maven.apache.org/maven2",
)
LINE = re.compile(
    r"^[| ]*[+\\]--- (?P<group>[^\s:]+):(?P<artifact>[^\s:]+)"
    r"(?::(?P<requested>[^\s]+))?(?: -> (?P<selected>[^\s]+))?(?P<flag> \([*cn]\))?\s*$"
)
SPDX = (
    (re.compile(r"apache.*2\.0|apache-2\.0|licenses/license-2\.0", re.I), "Apache-2.0"),
    (re.compile(r"\bmit\b|opensource\.org/licenses/mit", re.I), "MIT"),
    (re.compile(r"bsd[- ]?3|new bsd|bsd-3-clause|modified bsd", re.I), "BSD-3-Clause"),
    (re.compile(r"bsd[- ]?2|simplified bsd|bsd-2-clause", re.I), "BSD-2-Clause"),
    (re.compile(r"\bisc\b", re.I), "ISC"),
    (re.compile(r"unicode", re.I), "Unicode-3.0"),
    (re.compile(r"public domain|cc0", re.I), "CC0-1.0"),
)
COPYLEFT = re.compile(r"\b(?:A?GPL|LGPL|GNU)\b", re.I)
NS = re.compile(r"^\{[^}]*\}")


def resolve(android: Path, configuration: str) -> list[tuple[str, str, str]]:
    android = android.resolve()
    gradlew = android / ("gradlew.bat" if os.name == "nt" else "gradlew")
    output = subprocess.run(
        [str(gradlew), "-q", ":app:dependencies", "--configuration", configuration],
        cwd=android, check=True, capture_output=True, text=True,
    ).stdout
    found = {}
    for line in output.splitlines():
        match = LINE.match(line)
        if not match or (match["flag"] or "").strip() in {"(c)", "(n)"}:
            continue
        version = match["selected"] or match["requested"]
        if version:
            found[(match["group"], match["artifact"])] = version
    if not found:
        raise SystemExit(f"Gradle reported no {configuration} dependencies:\n{output[-2000:]}")
    return sorted((g, a, v) for (g, a), v in found.items())


def cached_pom(group: str, artifact: str, version: str) -> bytes | None:
    home = Path(os.environ.get("GRADLE_USER_HOME", Path.home() / ".gradle"))
    base = home / "caches/modules-2/files-2.1" / group / artifact / version
    for path in sorted(base.glob(f"*/{artifact}-{version}.pom")):
        return path.read_bytes()
    return None


def fetch_pom(group: str, artifact: str, version: str) -> bytes | None:
    data = cached_pom(group, artifact, version)
    if data is not None:
        return data
    path = f"{group.replace('.', '/')}/{artifact}/{version}/{artifact}-{version}.pom"
    for repository in REPOSITORIES:
        try:
            with urllib.request.urlopen(f"{repository}/{path}", timeout=30) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            if error.code != 404:
                raise
    return None


def children(element, name):
    return [child for child in element if NS.sub("", child.tag) == name]


def text(element, name):
    found = children(element, name)
    return (found[0].text or "").strip() if found else ""


def declared_licenses(group: str, artifact: str, version: str, depth: int = 0) -> list[dict]:
    data = fetch_pom(group, artifact, version)
    if data is None or depth > 6:
        return []
    root = ET.fromstring(data)
    licenses = [{"name": text(item, "name"), "url": text(item, "url")}
                for block in children(root, "licenses") for item in children(block, "license")]
    if licenses:
        return licenses
    parent = children(root, "parent")
    if parent:
        return declared_licenses(text(parent[0], "groupId"), text(parent[0], "artifactId"),
                                 text(parent[0], "version"), depth + 1)
    return []


def spdx(license: dict) -> str | None:
    label = f"{license['name']} {license['url']}"
    if COPYLEFT.search(label):
        return None
    for pattern, identifier in SPDX:
        if pattern.search(label):
            return identifier
    return None


def audit(android: Path, configuration: str) -> dict:
    artifacts, unknown = [], []
    for group, artifact, version in resolve(android, configuration):
        licenses = declared_licenses(group, artifact, version)
        identifiers = [spdx(item) for item in licenses]
        row = {"coordinate": f"{group}:{artifact}:{version}", "declared": licenses,
               "spdx": sorted({i for i in identifiers if i})}
        # A POM listing several licenses offers a choice; one known permissive
        # grant is enough. No license, or only unknown/copyleft ones, is not.
        if not row["spdx"]:
            unknown.append(row["coordinate"])
        artifacts.append(row)
    used = sorted({i for row in artifacts for i in row["spdx"][:1]})
    return {
        "schema_version": 1,
        "configuration": f":app:{configuration}",
        "artifact_count": len(artifacts),
        "license_expression": " AND ".join(used) if used else None,
        "unknown": unknown,
        "artifacts": artifacts,
    }


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--report", action="store_true")
    mode.add_argument("--enforce", action="store_true")
    parser.add_argument("--android", type=Path, default=Path("android"))
    parser.add_argument("--configuration", default="releaseRuntimeClasspath")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args(argv)
    report = audit(args.android, args.configuration)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"{report['artifact_count']} Maven runtime artifacts: {report['license_expression']}")
    for coordinate in report["unknown"]:
        print(f"UNKNOWN LICENSE {coordinate}")
    return 1 if args.enforce and report["unknown"] else 0


if __name__ == "__main__":
    sys.exit(main())
