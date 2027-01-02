#!/usr/bin/env python3
"""Create the Qt source distribution from the current Git commit."""

import argparse
import gzip
import hashlib
import io
import re
import subprocess
import tarfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "qt" / "build" / "dist"
FILES = [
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
    cmake = subprocess.check_output(["git", "show", f"{commit}:qt/CMakeLists.txt"], cwd=ROOT, text=True)
    match = re.search(r"(?im)^\s*project\(\s*Natiru\s+VERSION\s+(\d+\.\d+\.\d+)\s", cmake)
    if not match:
        parser.error("Cannot read the Natiru version from qt/CMakeLists.txt")
    version = match.group(1)
    if args.tag is not None and args.tag != f"qt-v{version}":
        parser.error(f"Expected qt-v{version}, got {args.tag}")

    DIST.mkdir(parents=True, exist_ok=True)
    name = f"natiru-qt-{version}"
    archive = DIST / f"{name}.tar.gz"
    snapshot = subprocess.check_output([
        "git", "-c", "core.autocrlf=false", "archive", "--format=tar", commit, "--", *FILES,
    ], cwd=ROOT)
    # FetchContent loads the Qt project directly from the archive root
    with (
        tarfile.open(fileobj=io.BytesIO(snapshot)) as source,
        gzip.GzipFile(archive, "wb", mtime=0) as compressed,
        tarfile.open(fileobj=compressed, mode="w") as package,
    ):
        for entry in source:
            if entry.isfile():
                entry.name = f"{name}/{entry.name.removeprefix('qt/')}"
                package.addfile(entry, source.extractfile(entry))
    sha = hashlib.sha256(archive.read_bytes()).hexdigest()
    with (DIST / f"{archive.name}.sha256").open("w", encoding="ascii", newline="\n") as f:
        f.write(f"{sha}  {archive.name}\n")
    print(f"{archive.relative_to(ROOT)}  {commit[:12]}  SHA256={sha}")


if __name__ == "__main__":
    main()
