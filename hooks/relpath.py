"""Print a repo-relative, forward-slash path. Usage: python relpath.py <repo_root> <target>."""
import sys
import os

repo, target = sys.argv[1], sys.argv[2]
try:
    print(os.path.relpath(target, repo).replace(os.sep, "/"))
except Exception:
    print(target)
