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
import io
import xml.etree.ElementTree as ET
import zipfile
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
# The Flutter engine's own Maven artifacts carry no POM license. They are the
# engine, covered by its aggregate notice (see check_distribution_licenses.py).
ENGINE_GROUP = "io.flutter"
ENGINE_REF = "LicenseRef-Flutter-Engine-Notices"
APACHE_TEXT_URL = "https://www.apache.org/licenses/LICENSE-2.0.txt"
# Licenses that must be reproduced in a binary (BSD, MIT) need their text with
# the copyright line. When an artifact does not carry it, the text is kept in
# licensing/maven-notices/<group>/<artifact>.txt (no ":" so Windows can check it out).
REPRODUCE = {"BSD-2-Clause", "BSD-3-Clause", "MIT", "ISC"}
SUPPLEMENTS = Path(__file__).resolve().parents[1] / "licensing/maven-notices"
NOTICE_NAME = re.compile(r"(?:^|/)(?:META-INF/)?(?:NOTICE|LICENSE)(?:\.txt|\.md)?$", re.I)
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


def artifact_files(group: str, artifact: str, version: str) -> list[Path]:
    home = Path(os.environ.get("GRADLE_USER_HOME", Path.home() / ".gradle"))
    base = home / "caches/modules-2/files-2.1" / group / artifact / version
    return sorted(p for ext in ("jar", "aar") for p in base.glob(f"*/{artifact}-{version}.{ext}"))


def embedded_notices(path: Path) -> dict[str, str]:
    """NOTICE and LICENSE files shipped inside a jar, or an aar and its classes.jar."""
    found = {}

    def scan(archive: zipfile.ZipFile, prefix: str):
        for name in archive.namelist():
            if NOTICE_NAME.search(name):
                found[prefix + name] = archive.read(name).decode("utf-8", errors="replace")
            elif name.endswith(".jar") and prefix == "":
                with zipfile.ZipFile(io.BytesIO(archive.read(name))) as inner:
                    scan(inner, name + "!/")

    with zipfile.ZipFile(path) as archive:
        scan(archive, "")
    return found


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
        coordinate = f"{group}:{artifact}:{version}"
        if group == ENGINE_GROUP:
            artifacts.append({"coordinate": coordinate, "declared": [], "spdx": [ENGINE_REF],
                              "note": "Flutter engine artifact; licensed by the engine's aggregate notice."})
            continue
        licenses = declared_licenses(group, artifact, version)
        identifiers = [spdx(item) for item in licenses]
        notices = {}
        for path in artifact_files(group, artifact, version):
            notices.update(embedded_notices(path))
        row = {"coordinate": coordinate, "declared": licenses,
               "spdx": sorted({i for i in identifiers if i}),
               "embedded_notices": sorted(notices), "_texts": notices}
        # A POM listing several licenses offers a choice; one known permissive
        # grant is enough. No license, or only unknown/copyleft ones, is not.
        if not row["spdx"]:
            unknown.append(row["coordinate"])
        artifacts.append(row)
    used = sorted({i for row in artifacts for i in row["spdx"][:1] if i != ENGINE_REF})
    return {
        "schema_version": 1,
        "configuration": f":app:{configuration}",
        "artifact_count": len(artifacts),
        "license_expression": " AND ".join(used) if used else None,
        "unknown": unknown,
        "artifacts": artifacts,
    }


def notice_text(report: dict, apache_text: str) -> str:
    """The Android licence-page notice: every library, its license, the texts
    the licenses require, and every NOTICE file the artifacts carry."""
    lines = [
        "Android runtime libraries (Maven)",
        "",
        "The Android app includes these libraries from Google Maven and Maven",
        f"Central ({report['configuration']}). Generated by",
        "scripts/android_maven_licenses.py from the libraries' published metadata.",
        "",
    ]
    by_license: dict[str, list[str]] = {}
    for row in report["artifacts"]:
        if ENGINE_REF in row["spdx"]:
            continue
        by_license.setdefault(row["spdx"][0] if row["spdx"] else "UNKNOWN", []).append(row["coordinate"])
    for identifier, coordinates in sorted(by_license.items()):
        lines += [f"{identifier}:"] + [f"  {c}" for c in coordinates] + [""]
    texts = {}
    for row in report["artifacts"]:
        for name, body in row.get("_texts", {}).items():
            body = body.strip()
            if body and body not in texts.values() and "Apache License" not in body[:200]:
                texts[f"{row['coordinate']} ({name})"] = body
    missing = []
    for row in report["artifacts"]:
        if not set(row["spdx"][:1]) & REPRODUCE:
            continue
        own = [b for b in row.get("_texts", {}).values() if "Apache License" not in b[:200]]
        group_artifact = row["coordinate"].rsplit(":", 1)[0]
        group, artifact = group_artifact.split(":", 1)
        supplement = SUPPLEMENTS / group / f"{artifact}.txt"
        if supplement.is_file():
            texts[f"{group_artifact} (licensing/maven-notices)"] = supplement.read_text(encoding="utf-8").strip()
        elif not own:
            missing.append(row["coordinate"])
    if missing:
        raise SystemExit("No license text with copyright for: " + ", ".join(missing)
                         + f"; add it under {SUPPLEMENTS}")
    for label, body in texts.items():
        lines += ["-" * 80, label, "", body, ""]
    lines += ["-" * 80, "Apache License, Version 2.0", "", apache_text.strip(), ""]
    return "\n".join(lines)


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--report", action="store_true")
    mode.add_argument("--enforce", action="store_true")
    parser.add_argument("--android", type=Path, default=Path("android"))
    parser.add_argument("--configuration", default="releaseRuntimeClasspath")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--notice", type=Path, help="Also write the licence-page notice text")
    args = parser.parse_args(argv)
    report = audit(args.android, args.configuration)
    if args.notice:
        with urllib.request.urlopen(APACHE_TEXT_URL, timeout=30) as response:
            apache_text = response.read().decode("utf-8")
        if "Version 2.0, January 2004" not in apache_text:
            raise SystemExit("Unexpected Apache License text")
        args.notice.parent.mkdir(parents=True, exist_ok=True)
        args.notice.write_text(notice_text(report, apache_text), encoding="utf-8")
    for row in report["artifacts"]:
        row.pop("_texts", None)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"{report['artifact_count']} Maven runtime artifacts: {report['license_expression']}")
    for coordinate in report["unknown"]:
        print(f"UNKNOWN LICENSE {coordinate}")
    return 1 if args.enforce and report["unknown"] else 0


if __name__ == "__main__":
    sys.exit(main())
