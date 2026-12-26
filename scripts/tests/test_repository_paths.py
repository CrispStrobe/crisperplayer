import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# Windows cannot check out these characters or names, and every CI job on a
# Windows runner starts with a checkout.
INVALID = set('<>:"|?*\\')
RESERVED = {"CON", "PRN", "AUX", "NUL", *(f"COM{i}" for i in range(1, 10)), *(f"LPT{i}" for i in range(1, 10))}


class RepositoryPathTests(unittest.TestCase):
    def test_every_tracked_path_can_be_checked_out_on_windows(self):
        paths = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, check=True,
                               capture_output=True, text=True).stdout.split("\0")
        bad = [path for path in paths if path and (
            INVALID & set(path)
            or any(part.split(".")[0].upper() in RESERVED or part.endswith((" ", "."))
                   for part in path.split("/")))]
        self.assertEqual(bad, [])


if __name__ == "__main__":
    unittest.main()
