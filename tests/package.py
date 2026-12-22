"""Build the single-folder alpha ZIP from a clean checkout. Run at repo root."""
from hashlib import sha256
from pathlib import Path
import re
import subprocess
import zipfile


def git(*args):
    return subprocess.check_output(["git", *args])


def build():
    root = Path("RaidRecall")
    if not root.is_dir() or git("status", "--porcelain", "--", "RaidRecall"):
        raise SystemExit("Run from the repository root with a clean RaidRecall directory.")
    rev = git("rev-parse", "HEAD").decode().strip()
    paths = sorted(git("ls-tree", "-r", "--name-only", rev, "RaidRecall").decode().splitlines())
    payload = {}
    for name in paths:
        path = Path(name)
        if path.is_symlink() or path.suffix not in {".lua", ".toc", ".xml", ".tga", ".ogg"}:
            raise SystemExit(f"Unexpected runtime path {name}")
        data = git("show", f"{rev}:{name}")
        if data != path.read_bytes():
            raise SystemExit(f"Checkout bytes differ for {name}. Verify LF line endings.")
        payload[name] = data
    manifest = payload["RaidRecall/RaidRecall.toc"].decode("utf-8")
    version = re.search(r"^## Version: ([0-9A-Za-z.-]+)$", manifest, re.M).group(1)
    target = Path("dist") / f"RaidRecall-{version}.zip"
    target.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(target, "x") as out:
        for name, data in payload.items():
            info = zipfile.ZipInfo(name, (2026, 12, 22, 0, 0, 0))
            info.external_attr = 0o100644 << 16
            out.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(target) as result:
        if result.namelist() != paths or result.testzip() is not None:
            raise SystemExit("Archive contents differ")
        for name in paths:
            if sha256(result.read(name)).digest() != sha256(payload[name]).digest():
                raise SystemExit(f"Hash mismatch for {name}")
    print(rev, len(paths), target, sha256(target.read_bytes()).hexdigest())


if __name__ == "__main__":
    build()
