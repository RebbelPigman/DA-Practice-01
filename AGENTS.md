# AGENTS.md

## Project Context
- Project overview, dataset details, findings, file map, and rerun steps: see `README.md`.

## Writing and Formatting Rules
- Never use em dashes or en dashes in responses, docs, code comments, or commit messages. Use hyphens, colons, commas, or parentheses instead.
- Frame findings strictly as observational associations on a public practice dataset, never as causal claims or pricing advice.

## Data and Files Never to Edit
- Never edit or overwrite `data/raw/insurance.csv`.
- Do not commit binary SQLite files (`data/warehouse/*.sqlite`, `data/warehouse/*.db`); keep the database rebuildable from `sql/00_schema.sql` and the CSV.
- Do not edit `strat-A.md` (gitignored planning reference).

## Conventions
- BMI cutoffs match Excel `bmi_class`: underweight `< 18.5`, normal `< 25`, overweight `< 30`, obese `>= 30`.
- Raw CSV has 1,338 rows; cleaned working data has 1,337 rows (1 exact duplicate dropped).
- Keep the Python environment pinned in `requirements.txt`.
- Record verified row counts in SQL comments and `sql/01_load_notes.md` only after actually running against a fresh database load; never fabricate query counts.
