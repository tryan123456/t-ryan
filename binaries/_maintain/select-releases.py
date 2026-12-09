"""Pick, for each tool in releases.tsv, the release to put in binaries/.

The rule: the newest non-draft, non-prerelease GitHub release published on or
before CUTOFF (today minus 14 days by default) that has exactly one asset
matching the tool's regex. Prints one TSV row per tool:

  name repo kind tag published asset size digest url

`digest` is the sha256 GitHub records for the asset; check the downloaded file
against it. Needs an authenticated `gh` (GH_CONFIG_DIR=.gh in this repo).

usage: python3 -I binaries/_maintain/select-releases.py [CUTOFF as YYYY-MM-DD]
"""
import datetime
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
cutoff = sys.argv[1] if len(sys.argv) > 1 else str(datetime.date.today() - datetime.timedelta(days=14))

for line in open(os.path.join(HERE, "releases.tsv")):
    if line.startswith("#") or not line.strip():
        continue
    name, repo, rx, kind = line.rstrip("\n").split("\t")[:4]
    rels = json.loads(subprocess.check_output(["gh", "api", f"repos/{repo}/releases?per_page=30"]))
    pick = None
    for r in rels:
        if r["draft"] or r["prerelease"] or r["tag_name"] in ("nightly", "stable"):
            continue
        if r["published_at"][:10] > cutoff:
            continue
        assets = [a for a in r["assets"] if re.search(rx, a["name"])]
        if len(assets) == 1:
            pick = (r, assets[0])
            break
    if not pick:
        print(f"{name}: no release on or before {cutoff} matches {rx}", file=sys.stderr)
        continue
    r, a = pick
    print("\t".join([name, repo, kind, r["tag_name"], r["published_at"][:10], a["name"],
                     str(a["size"]), a.get("digest") or "null", a["browser_download_url"]]))
