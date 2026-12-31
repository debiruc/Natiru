#!/usr/bin/env python3
"""Create the Qt source distribution from the current Git commit."""

import argparse
import hashlib
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "build" / "dist"
FILES = [
    "CMakeLists.txt",
    "LICENSE",
    "THIRD_PARTY_NOTICES.md",
    "qt/CMakeLists.txt",
    "qt/src",
    "qt/gallery",
    "shared/fonts",
    "shared/icons/lucide/lucide.ttf",
    "shared/icons/lucide/LICENSE",
]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", help="Require a matching qt-vX.Y.Z release tag")
    args = parser.parse_args()
    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    cmake = subprocess.check_output(["git", "show", f"{commit}:CMakeLists.txt"], cwd=ROOT, text=True)
    match = re.search(r"(?im)^\s*project\(\s*Natiru\s+VERSION\s+(\d+\.\d+\.\d+)\s", cmake)
    if not match:
        parser.error("Cannot read the Natiru version from CMakeLists.txt")
    version = match.group(1)
    if args.tag is not None and args.tag != f"qt-v{version}":
        parser.error(f"Expected qt-v{version}, got {args.tag}")

    DIST.mkdir(parents=True, exist_ok=True)
    name = f"natiru-qt-{version}"
    archive = DIST / f"{name}.tar.gz"
    subprocess.run([
        "git", "-c", "core.autocrlf=false", "archive", "--format=tar.gz",
        f"--prefix={name}/", f"--output={archive}", commit, "--", *FILES,
    ], cwd=ROOT, check=True)
    sha = hashlib.sha256(archive.read_bytes()).hexdigest()
    with (DIST / f"{archive.name}.sha256").open("w", encoding="ascii", newline="\n") as f:
        f.write(f"{sha}  {archive.name}\n")
    print(f"{archive.relative_to(ROOT)}  {commit[:12]}  SHA256={sha}")


if __name__ == "__main__":
    main()
