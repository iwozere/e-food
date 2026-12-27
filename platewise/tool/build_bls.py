#!/usr/bin/env python3
"""
build_bls.py — Build the German nutrient database (BLS) asset
=============================================================

Downloads the Bundeslebensmittelschlüssel (BLS) from the Max Rubner-Institut and
writes assets/db/bls.db: one row per food with German and English names and the
values Platewise uses (kcal, protein, carbs, fat, fibre per 100 g). See CR-11.

Source:   https://www.blsdb.de/download
Licence:  CC BY 4.0. Attribution (shown in the app, Settings > Data sources):
          Max Rubner-Institut (2025): Bundeslebensmittelschlüssel (BLS),
          Version 4.0 — Deutsche Nährstoffdatenbank. Karlsruhe.
          DOI: 10.25826/Data20251217-134202-0
          The bundled file is adapted: a subset of the nutrients.

USAGE (from the platewise directory, needs `pip install openpyxl`):
    python tool/build_bls.py                 # download and build
    python tool/build_bls.py --zip FILE.zip  # build from a downloaded zip

If a previous assets/db/bls.db exists, a change report is printed (foods added,
removed, kcal changed by more than 10 %). After a rebuild with changes, bump
_blsAssetVersion in lib/core/database/app_database.dart. The full refresh
procedure is in docs/release-and-assets.md.
"""

import argparse
import datetime
import hashlib
import io
import re
import sqlite3
import sys
import urllib.request
import zipfile
from pathlib import Path

DOWNLOAD_URL = "https://www.blsdb.de/assets/uploads/BLS_4_0_2025_DE.zip"

ASSET_DIR = Path(__file__).parent.parent / "assets" / "db"
OUTPUT_PATH = ASSET_DIR / "bls.db"

LICENCE = "CC BY 4.0"
CITATION_TEMPLATE = (
    "Max Rubner-Institut ({year}): Bundeslebensmittelschlüssel (BLS), "
    "Version {version} — Deutsche Nährstoffdatenbank. Karlsruhe."
)
DOI = "10.25826/Data20251217-134202-0"

# Output column -> BLS component code (first header column starting with it).
NUTRIENTS = {
    "kcal_per_100g": "ENERCC",
    "protein_per_100g": "PROT625",
    "carbs_per_100g": "CHO",
    "fat_per_100g": "FAT",
    "fiber_per_100g": "FIBT",
}

# Groups X and Y hold recipe-calculated dishes.
DISH_GROUPS = {"X", "Y"}


def download(url: str) -> bytes:
    print(f"Downloading BLS from:\n  {url}")
    req = urllib.request.Request(url, headers={"User-Agent": "Platewise build_bls.py"})
    with urllib.request.urlopen(req, timeout=120) as resp:
        data = resp.read()
    print(f"  Downloaded {len(data) // 1024} KB.")
    return data


def open_data_sheet(zip_bytes: bytes):
    """Returns (rows iterator, version, file date) from the zip's data workbook."""
    try:
        import openpyxl
    except ImportError:
        sys.exit("ERROR: openpyxl is required. Run: pip install openpyxl")

    zf = zipfile.ZipFile(io.BytesIO(zip_bytes))
    names = [n for n in zf.namelist() if re.search(r"BLS_[\d_]+_Daten_.*\.xlsx$", n)]
    if len(names) != 1:
        sys.exit(f"ERROR: expected one BLS_*_Daten_*.xlsx in the zip, found {names}")
    info = zf.getinfo(names[0])
    m = re.search(r"BLS_(\d+)_(\d+)_Daten", names[0])
    if m is None:
        sys.exit(f"ERROR: no version in the file name {names[0]}")
    version = f"{m.group(1)}.{m.group(2)}"
    file_date = datetime.date(*info.date_time[:3]).isoformat()
    print(f"  Data file {names[0]} (version {version}, dated {file_date})")

    wb = openpyxl.load_workbook(io.BytesIO(zf.read(info)), read_only=True, data_only=True)
    return wb.worksheets[0].iter_rows(values_only=True), version, file_date


def column_index(header: tuple) -> dict:
    """Maps the needed fields to header positions; exits if any is missing."""
    lowered = [str(h or "").strip() for h in header]
    idx = {}
    for field, wanted in (("code", "BLS Code"),
                          ("name_de", "Lebensmittelbezeichnung"),
                          ("name_en", "Food name")):
        if wanted not in lowered:
            sys.exit(f"ERROR: column '{wanted}' not found. Header starts {lowered[:5]}")
        idx[field] = lowered.index(wanted)
    for field, code in NUTRIENTS.items():
        # Each nutrient has value, "Datenherkunft" and "Referenz" columns that all
        # start with the code: the value column is the first one.
        pos = next((i for i, h in enumerate(lowered) if h.split(" ")[0] == code), None)
        if pos is None:
            sys.exit(f"ERROR: nutrient column {code} not found")
        idx[field] = pos
    return idx


def to_float(value):
    if value is None or value == "":
        return None
    try:
        return float(str(value).replace(",", "."))
    except ValueError:
        return None


def parse(rows) -> list[dict]:
    idx = column_index(next(rows))
    records, skipped = [], 0
    for row in rows:
        code = str(row[idx["code"]] or "").strip()
        name_de = str(row[idx["name_de"]] or "").strip()
        name_en = str(row[idx["name_en"]] or "").strip()
        values = {f: to_float(row[idx[f]]) for f in NUTRIENTS}
        if not code or not name_de or not name_en or values["kcal_per_100g"] is None:
            skipped += 1
            continue
        records.append({
            "code": code,
            "name_de": name_de,
            "name_en": name_en,
            "food_group": code[0],
            "is_dish": 1 if code[0] in DISH_GROUPS else 0,
            **values,
        })
    codes = [r["code"] for r in records]
    if len(codes) != len(set(codes)):
        sys.exit("ERROR: duplicate BLS codes in the source")
    print(f"  Parsed {len(records)} foods, skipped {skipped} incomplete rows.")
    return records


def read_previous(path: Path) -> dict:
    if not path.exists():
        return {}
    conn = sqlite3.connect(str(path))
    try:
        return {code: (name, kcal) for code, name, kcal in conn.execute(
            "SELECT code, name_en, kcal_per_100g FROM foods")}
    except sqlite3.Error:
        return {}
    finally:
        conn.close()


def change_report(old: dict, records: list[dict]) -> None:
    if not old:
        print("\nNo previous bls.db: no change report.")
        return
    new = {r["code"]: (r["name_en"], r["kcal_per_100g"]) for r in records}
    added = sorted(set(new) - set(old))
    removed = sorted(set(old) - set(new))
    changed = [
        (c, old[c][0], old[c][1], new[c][1]) for c in sorted(set(old) & set(new))
        if abs(new[c][1] - old[c][1]) > 0.10 * max(old[c][1], 1)
    ]
    print(f"\nChange report: {len(added)} added, {len(removed)} removed, "
          f"{len(changed)} with kcal changed > 10 %")
    for c in added[:20]:
        print(f"  + {c} {new[c][0]} ({new[c][1]:.0f} kcal)")
    for c in removed[:20]:
        print(f"  - {c} {old[c][0]}")
    for c, name, before, after in changed[:20]:
        print(f"  ~ {c} {name}: {before:.0f} -> {after:.0f} kcal")
    if max(len(added), len(removed), len(changed)) > 20:
        print("  (first 20 of each listed)")


def build_sqlite(records: list[dict], meta: dict, output: Path) -> None:
    output.parent.mkdir(parents=True, exist_ok=True)
    tmp = output.with_suffix(".tmp")
    if tmp.exists():
        tmp.unlink()
    conn = sqlite3.connect(str(tmp))
    try:
        conn.executescript("""
            CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
            CREATE TABLE foods (
              code             TEXT PRIMARY KEY,
              name_de          TEXT NOT NULL,
              name_en          TEXT NOT NULL,
              food_group       TEXT NOT NULL,
              is_dish          INTEGER NOT NULL,
              kcal_per_100g    REAL NOT NULL,
              protein_per_100g REAL,
              carbs_per_100g   REAL,
              fat_per_100g     REAL,
              fiber_per_100g   REAL
            );
            CREATE INDEX foods_name_en ON foods(name_en COLLATE NOCASE);
            CREATE INDEX foods_name_de ON foods(name_de COLLATE NOCASE);
        """)
        conn.executemany("INSERT INTO meta VALUES (?, ?)", sorted(meta.items()))
        cols = ["code", "name_de", "name_en", "food_group", "is_dish", *NUTRIENTS]
        conn.executemany(
            f"INSERT INTO foods ({', '.join(cols)}) VALUES ({', '.join('?' * len(cols))})",
            [tuple(r[c] for c in cols) for r in records],
        )
        conn.commit()
        conn.execute("VACUUM")
    finally:
        conn.close()
    tmp.replace(output)
    print(f"\nWrote {len(records)} foods to {output} ({output.stat().st_size // 1024} KB)")


def main() -> None:
    ap = argparse.ArgumentParser(description="Build assets/db/bls.db from the BLS.")
    ap.add_argument("--zip", type=Path, help="use a downloaded BLS zip")
    args = ap.parse_args()

    print("=== Platewise BLS asset builder ===\n")
    raw = args.zip.read_bytes() if args.zip else download(DOWNLOAD_URL)
    sha256 = hashlib.sha256(raw).hexdigest()
    print(f"  SHA-256 {sha256}")

    rows, version, file_date = open_data_sheet(raw)
    records = parse(rows)
    change_report(read_previous(OUTPUT_PATH), records)

    meta = {
        "source_version": version,
        "source_date": file_date,
        "source_url": DOWNLOAD_URL,
        "source_size": str(len(raw)),
        "source_sha256": sha256,
        "built_at": datetime.date.today().isoformat(),
        "licence": LICENCE,
        "citation": CITATION_TEMPLATE.format(year=file_date[:4], version=version),
        "doi": DOI,
        "food_count": str(len(records)),
    }
    build_sqlite(records, meta, OUTPUT_PATH)
    print("""
Next: if the change report listed changes, bump _blsAssetVersion in
lib/core/database/app_database.dart, run flutter test, and commit bls.db.""")


if __name__ == "__main__":
    main()
