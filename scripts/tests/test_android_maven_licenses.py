import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import android_maven_licenses as maven

GRADLE = """
releaseRuntimeClasspath - Resolved configuration for runtime for variant: release
+--- project :just_audio
|    +--- androidx.media3:media3-exoplayer:1.4.1
|    |    \\--- androidx.media3:media3-common:1.4.1
|    \\--- androidx.core:core:1.13.1 -> 1.15.0 (*)
+--- org.jetbrains.kotlin:kotlin-stdlib:{strictly 2.3.20} -> 2.3.20 (c)
+--- com.example:unresolved:1.0 (n)
+--- io.flutter:flutter_embedding_release:1.0.0-abc
\\--- org.jetbrains.kotlin:kotlin-stdlib -> 2.3.20
"""

POMS = {
    ("androidx.media3", "media3-exoplayer", "1.4.1"): b"""<project xmlns="http://maven.apache.org/POM/4.0.0">
      <licenses><license><name>The Apache Software License, Version 2.0</name>
      <url>http://www.apache.org/licenses/LICENSE-2.0.txt</url></license></licenses></project>""",
    ("androidx.media3", "media3-common", "1.4.1"): b"""<project><parent><groupId>androidx.media3</groupId>
      <artifactId>parent</artifactId><version>1.4.1</version></parent></project>""",
    ("androidx.media3", "parent", "1.4.1"): b"""<project><licenses><license><name>Apache-2.0</name></license></licenses></project>""",
    ("androidx.core", "core", "1.15.0"): b"""<project><licenses><license><name>MIT License</name></license></licenses></project>""",
    ("org.jetbrains.kotlin", "kotlin-stdlib", "2.3.20"): b"""<project><licenses>
      <license><name>GNU General Public License, version 2, with the Classpath Exception</name></license></licenses></project>""",
}


class MavenLicenseTests(unittest.TestCase):
    def audit(self):
        completed = type("Completed", (), {"stdout": GRADLE})()
        with patch.object(maven.subprocess, "run", return_value=completed), \
                patch.object(maven, "fetch_pom", side_effect=lambda g, a, v: POMS.get((g, a, v))):
            with patch.object(maven, "artifact_files", return_value=[]):
                return maven.audit(Path("android"), "releaseRuntimeClasspath")

    def test_resolved_versions_parents_and_unknowns(self):
        report = self.audit()
        rows = {row["coordinate"]: row["spdx"] for row in report["artifacts"]}
        self.assertEqual(rows, {
            "androidx.core:core:1.15.0": ["MIT"],
            "androidx.media3:media3-common:1.4.1": ["Apache-2.0"],
            "androidx.media3:media3-exoplayer:1.4.1": ["Apache-2.0"],
            "org.jetbrains.kotlin:kotlin-stdlib:2.3.20": [],
            "io.flutter:flutter_embedding_release:1.0.0-abc": [maven.ENGINE_REF],
        })
        self.assertEqual(report["unknown"], ["org.jetbrains.kotlin:kotlin-stdlib:2.3.20"])
        self.assertEqual(report["license_expression"], "Apache-2.0 AND MIT")

    def test_notice_lists_libraries_and_embedded_texts(self):
        with patch.object(maven, "artifact_files", return_value=[]):
            report = self.audit()
        report["artifacts"][0]["_texts"] = {"META-INF/NOTICE": "Core notice"}
        text = maven.notice_text(report, "Apache License\nVersion 2.0, January 2004")
        self.assertIn("Apache-2.0:\n  androidx.media3:media3-common:1.4.1", text)
        self.assertIn("Core notice", text)
        self.assertIn("UNKNOWN:\n  org.jetbrains.kotlin:kotlin-stdlib:2.3.20", text)
        self.assertNotIn("io.flutter", text)

    def test_bsd_and_mit_texts_must_be_reproduced(self):
        with patch.object(maven, "artifact_files", return_value=[]):
            report = self.audit()
        # androidx.core is MIT here and carries no license text of its own.
        with self.assertRaises(SystemExit):
            maven.notice_text(report, "Apache License\nVersion 2.0, January 2004")
        core = next(r for r in report["artifacts"] if r["coordinate"].startswith("androidx.core:"))
        core["_texts"] = {"META-INF/LICENSE": "MIT License\nCopyright (c) Example"}
        self.assertIn("Copyright (c) Example",
                      maven.notice_text(report, "Apache License\nVersion 2.0, January 2004"))

    def test_copyleft_and_unrecognized_names_are_not_mapped(self):
        for name in ("GNU Lesser General Public License", "Eclipse Public License 2.0", "BSD"):
            with self.subTest(name=name):
                self.assertIsNone(maven.spdx({"name": name, "url": ""}))


if __name__ == "__main__":
    unittest.main()
