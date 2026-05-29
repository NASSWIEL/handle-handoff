"""Single source of truth for the active spec-kit task.

Usage: python active_task.py <repo_root> [feature_dir_override]
Prints exactly two lines:
  FEATURE=<repo-relative feature dir, or empty>
  TASK=<Txxx, or empty when tasks.md has no '- [ ]' line>

The optional override lets tests target a feature dir without editing feature.json.
Pure stdlib; no jq, no model, no clock.
"""
import sys
import os
import json
import re

repo = sys.argv[1]
override = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] else ""

feature = override
if not feature:
    try:
        # utf-8-sig tolerates a BOM if some editor added one.
        with open(os.path.join(repo, ".specify", "feature.json"), encoding="utf-8-sig") as f:
            feature = (json.load(f).get("feature_directory") or "").strip()
    except Exception:
        feature = ""

# Normalize so downstream paths are clean (no backslashes / trailing slash).
feature = feature.replace("\\", "/").rstrip("/")

task = ""
if feature:
    try:
        with open(os.path.join(repo, feature, "tasks.md"), encoding="utf-8-sig") as f:
            for line in f:
                # First unchecked task id wins. \s+ tolerates extra spaces/tabs;
                # the id is T\d+, never the [US..] story tag.
                m = re.match(r"^- \[ \]\s+(T\d+)\b", line)
                if m:
                    task = m.group(1)
                    break
    except Exception:
        pass

print("FEATURE=" + feature)
print("TASK=" + task)
