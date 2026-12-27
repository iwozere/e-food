#!/usr/bin/env python3
"""
check_bls_update.py — Is a newer BLS than the bundled one available? (CR-11-E)
==============================================================================

Compares assets/db/bls.db (its `meta` table, written by build_bls.py) with
https://www.blsdb.de/download:

  - the download page links a different BLS zip than the one we built from,
  - it cites a different DOI, or
  - our zip's URL no longer answers, or answers with a different size.

Prints what it found. Exit code 0 = up to date, 10 = update (or a change worth
a look), 1 = the check itself failed. With GITHUB_OUTPUT set (GitHub Actions)
it also writes `changed=true|false` and a `report` for the issue body.

It never rebuilds anything: a new BLS version needs build_bls.py, its change
report and a test run (docs/release-and-assets.md, "Regenerate BLS").
"""

import argparse
import html
import os
import re
import sqlite3
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

DB_PATH = Path(__file__).parent.parent / "assets" / "db" / "bls.db"
DOWNLOAD_PAGE = "https://www.blsdb.de/download"
HEADERS = {"User-Agent": "Platewise check_bls_update.py"}
UPDATE = 10


def bundled_meta(db: Path) -> dict:
    conn = sqlite3.connect(f"file:{db.as_posix()}?mode=ro", uri=True)
    try:
        return dict(conn.execute("SELECT key, value FROM meta"))
    finally:
        conn.close()


def fetch(url: str, method: str = "GET"):
    req = urllib.request.Request(url, headers=HEADERS, method=method)
    return urllib.request.urlopen(req, timeout=60)


def download_page() -> tuple[list[str], set[str]]:
    """Zip file names and DOIs the download page shows. Links there are
    entity-encoded and carry a session token, so only the file name counts."""
    with fetch(DOWNLOAD_PAGE) as resp:
        page = html.unescape(resp.read().decode("utf-8", errors="replace"))
    zips = {m.group(1) for m in re.finditer(r'(BLS_[\w.-]+?\.zip)', page, flags=re.I)}
    dois = set(re.findall(r"doi\.org/(10\.[^\s\"'<>]+)", page))
    return sorted(zips), dois


def main() -> int:
    ap = argparse.ArgumentParser(description="Check for a newer BLS version.")
    ap.add_argument("--db", type=Path, default=DB_PATH, help="bls.db to compare")
    meta = bundled_meta(ap.parse_args().db)
    ours = meta.get("source_url", "")
    findings = []

    ours_file = urllib.parse.urlparse(ours).path.rsplit("/", 1)[-1]
    try:
        zips, dois = download_page()
    except (urllib.error.URLError, TimeoutError) as e:
        print(f"Could not read {DOWNLOAD_PAGE}: {e}")
        return 1
    if not zips:
        findings.append(f"{DOWNLOAD_PAGE} links no BLS zip any more (page changed?).")
    for z in zips:
        if z != ours_file:
            findings.append(f"The download page links {z} (we built from {ours_file}).")
    for doi in sorted(dois - {meta.get("doi")}):
        findings.append(f"The download page cites DOI {doi} (we have {meta.get('doi')}).")

    try:
        with fetch(ours, method="HEAD") as resp:
            size = resp.headers.get("Content-Length")
        if size and size != meta.get("source_size"):
            findings.append(
                f"{ours} is now {size} bytes (built from {meta.get('source_size')}).")
    except urllib.error.HTTPError as e:
        findings.append(f"{ours} answers HTTP {e.code}.")
    except (urllib.error.URLError, TimeoutError) as e:
        print(f"Could not reach {ours}: {e}")
        return 1

    head = (f"Bundled: BLS {meta.get('source_version')} from {ours} "
            f"(file dated {meta.get('source_date')}, built {meta.get('built_at')}).")
    report = "\n".join([head, "", *[f"- {f}" for f in findings]]) if findings else head
    print(report if findings else f"Up to date. {head}")

    out = os.environ.get("GITHUB_OUTPUT")
    if out:
        with open(out, "a", encoding="utf-8") as f:
            f.write(f"changed={'true' if findings else 'false'}\n")
            f.write(f"report<<EOF_REPORT\n{report}\nEOF_REPORT\n")
    return UPDATE if findings else 0


if __name__ == "__main__":
    sys.exit(main())
