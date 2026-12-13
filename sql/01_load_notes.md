# SQL Load Notes (P4, Day 12)

## Source Data
- Preferred cleaned table: `data/interim/insurance_clean.csv` (1,337 rows, 1 exact duplicate removed from `data/raw/insurance.csv`).
- Fallback in `sql/load_sqlite.py`: if `data/interim/insurance_clean.csv` does not exist yet, the loader reads `data/raw/insurance.csv` and drops exact duplicate rows in memory without modifying the raw file.

## How to Rebuild the SQLite Database
The SQLite file (`data/warehouse/insurance.sqlite`) is gitignored and rebuilt from `sql/00_schema.sql` plus the CSV:

```bash
python3 sql/load_sqlite.py
sqlite3 data/warehouse/insurance.sqlite < sql/02_analysis.sql
```

## Mapping Rules During Load
- `policy_id`: sequential integer `1..1337` (the raw CSV has no ID column).
- `region_id`: looked up from `region.region_name` (`northeast=1`, `northwest=2`, `southeast=3`, `southwest=4`).
- `risk_id`: looked up from `(smoker, bmi_band)` in `risk_profile`, using WHO cutoffs matching Excel `bmi_class` (`<18.5` underweight, `<25` normal, `<30` overweight, `>=30` obese).

## Row-Count Verification
Run `python3 sql/load_sqlite.py` and record the verified counts below:

- Raw CSV rows: 1,338
- Cleaned CSV rows: 1,337 (`<verify after load>`)
- `region` rows: 4 (`<verify after load>`)
- `risk_profile` rows: 8 (`<verify after load>`)
- `policy` rows: 1,337 (`<verify after load>`)
- 3-table `INNER JOIN` rows: 1,337 (`<verify after load>`)

## Integrity Notes
- `PRAGMA foreign_keys = ON` is enabled before schema creation and data load.
- Every `policy` row must reference a valid `region_id` in `region` and a valid `risk_id` in `risk_profile`.
- No repeating `region_name`, `smoker`, or `bmi_band` strings are stored in `policy`.
