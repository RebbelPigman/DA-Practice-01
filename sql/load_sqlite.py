"""Rebuild data/warehouse/insurance.sqlite from sql/00_schema.sql and the CSV."""

from __future__ import annotations

import csv
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCHEMA_PATH = ROOT / "sql" / "00_schema.sql"
CLEAN_CSV = ROOT / "data" / "interim" / "insurance_clean.csv"
RAW_CSV = ROOT / "data" / "raw" / "insurance.csv"
DB_PATH = ROOT / "data" / "warehouse" / "insurance.sqlite"


def bmi_band(bmi: float) -> str:
    """Bucket BMI using the WHO cutoffs from Excel bmi_class."""
    if bmi < 18.5:
        return "underweight"
    if bmi < 25.0:
        return "normal"
    if bmi < 30.0:
        return "overweight"
    return "obese"


def load_rows() -> tuple[Path, list[dict[str, str]]]:
    """Read cleaned CSV if present, otherwise deduplicate raw CSV in memory."""
    if CLEAN_CSV.exists():
        with CLEAN_CSV.open(newline="", encoding="utf-8") as f:
            return CLEAN_CSV, list(csv.DictReader(f))

    seen: set[tuple[str, ...]] = set()
    deduped: list[dict[str, str]] = []
    with RAW_CSV.open(newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            key = tuple(row[col] for col in reader.fieldnames or ())
            if key not in seen:
                seen.add(key)
                deduped.append(row)
    return RAW_CSV, deduped


def main() -> None:
    source_path, rows = load_rows()
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    if DB_PATH.exists():
        DB_PATH.unlink()

    with sqlite3.connect(DB_PATH) as conn:
        conn.execute("PRAGMA foreign_keys = ON;")
        conn.executescript(SCHEMA_PATH.read_text(encoding="utf-8"))

        region_map = dict(
            conn.execute("SELECT region_name, region_id FROM region").fetchall()
        )
        risk_map = {
            (smoker, band): risk_id
            for risk_id, smoker, band in conn.execute(
                "SELECT risk_id, smoker, bmi_band FROM risk_profile"
            ).fetchall()
        }

        policy_records = []
        for idx, row in enumerate(rows, start=1):
            bmi_val = float(row["bmi"])
            band = bmi_band(bmi_val)
            policy_records.append(
                (
                    idx,
                    int(row["age"]),
                    row["sex"].strip().lower(),
                    bmi_val,
                    int(row["children"]),
                    float(row["charges"]),
                    region_map[row["region"].strip().lower()],
                    risk_map[(row["smoker"].strip().lower(), band)],
                )
            )

        conn.executemany(
            """
            INSERT INTO policy (
                policy_id, age, sex, bmi, children, charges, region_id, risk_id
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            policy_records,
        )
        conn.commit()

        region_count = conn.execute("SELECT COUNT(*) FROM region").fetchone()[0]
        risk_count = conn.execute("SELECT COUNT(*) FROM risk_profile").fetchone()[0]
        policy_count = conn.execute("SELECT COUNT(*) FROM policy").fetchone()[0]
        join_count = conn.execute(
            """
            SELECT COUNT(*)
            FROM policy AS p
            INNER JOIN region       AS r  ON p.region_id = r.region_id
            INNER JOIN risk_profile AS rp ON p.risk_id   = rp.risk_id
            """
        ).fetchone()[0]

    print(f"Source CSV:   {source_path.relative_to(ROOT)} ({len(rows)} cleaned rows)")
    print(f"Database:     {DB_PATH.relative_to(ROOT)}")
    print(f"region:       {region_count}")
    print(f"risk_profile: {risk_count}")
    print(f"policy:       {policy_count}")
    print(f"3-table join: {join_count}")


if __name__ == "__main__":
    main()
