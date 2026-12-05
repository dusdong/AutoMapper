"""记录本地预发行制包的 Git 基点和工作树差异摘要。"""

from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import sys


source = Path(sys.argv[1])


def git(*args):
    return subprocess.check_output(["git", *args], cwd=source)


def hash_untracked(name):
    path = source / os.fsdecode(name)
    content = os.fsencode(os.readlink(path)) if path.is_symlink() else path.read_bytes()
    return sha256(content).hexdigest()


untracked = git("ls-files", "--others", "--exclude-standard", "-z").split(b"\0")
print(json.dumps({
    "commit": git("rev-parse", "HEAD").decode().strip(),
    "tree": git("rev-parse", "HEAD^{tree}").decode().strip(),
    "status": git("status", "--porcelain=v1", "--untracked-files=all").decode(),
    "trackedDiffSha256": sha256(git("diff", "HEAD", "--binary", "--no-ext-diff", "--no-textconv",
                                   "--no-renames", "--full-index", "--no-color")).hexdigest(),
    "untrackedSha256": {os.fsdecode(name): hash_untracked(name) for name in untracked if name},
}, indent=2, sort_keys=True))
