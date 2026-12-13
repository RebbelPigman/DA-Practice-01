-- P4 (Day 12): Normalised schema for insurance dataset (SQLite)
-- Enable foreign keys before loading or querying:
PRAGMA foreign_keys = ON;

DROP VIEW IF EXISTS v_region_risk_summary;
DROP TABLE IF EXISTS policy;
DROP TABLE IF EXISTS risk_profile;
DROP TABLE IF EXISTS region;

-- 1. region table (lookup: 4 US regions plus geographic zone attribute)
CREATE TABLE region (
    region_id   INTEGER PRIMARY KEY,
    region_name TEXT    NOT NULL UNIQUE,
    region_code TEXT    NOT NULL UNIQUE,
    us_zone     TEXT    NOT NULL CHECK (us_zone IN ('north', 'south'))
);

-- 2. risk_profile table (lookup: smoker status x WHO BMI band, 8 rows)
--    BMI cutoffs match Excel bmi_class:
--    underweight < 18.5, normal < 25, overweight < 30, obese >= 30.
CREATE TABLE risk_profile (
    risk_id  INTEGER PRIMARY KEY,
    smoker   TEXT    NOT NULL CHECK (smoker IN ('yes', 'no')),
    bmi_band TEXT    NOT NULL CHECK (bmi_band IN ('underweight', 'normal', 'overweight', 'obese')),
    min_bmi  REAL    NOT NULL CHECK (min_bmi >= 0),
    max_bmi  REAL             CHECK (max_bmi IS NULL OR max_bmi > min_bmi),
    UNIQUE (smoker, bmi_band)
);

-- 3. policy table (fact: 1,337 cleaned rows from insurance.csv)
CREATE TABLE policy (
    policy_id INTEGER PRIMARY KEY,
    age       INTEGER NOT NULL CHECK (age > 0),
    sex       TEXT    NOT NULL CHECK (sex IN ('female', 'male')),
    bmi       REAL    NOT NULL CHECK (bmi > 0),
    children  INTEGER NOT NULL CHECK (children >= 0),
    charges   REAL    NOT NULL CHECK (charges >= 0),
    region_id INTEGER NOT NULL,
    risk_id   INTEGER NOT NULL,
    FOREIGN KEY (region_id) REFERENCES region(region_id),
    FOREIGN KEY (risk_id)   REFERENCES risk_profile(risk_id)
);

-- Seed lookup tables
INSERT INTO region (region_id, region_name, region_code, us_zone) VALUES
    (1, 'northeast', 'NE', 'north'),
    (2, 'northwest', 'NW', 'north'),
    (3, 'southeast', 'SE', 'south'),
    (4, 'southwest', 'SW', 'south');

INSERT INTO risk_profile (risk_id, smoker, bmi_band, min_bmi, max_bmi) VALUES
    (1, 'no',  'underweight',  0.0, 18.5),
    (2, 'no',  'normal',      18.5, 25.0),
    (3, 'no',  'overweight',  25.0, 30.0),
    (4, 'no',  'obese',       30.0, NULL),
    (5, 'yes', 'underweight',  0.0, 18.5),
    (6, 'yes', 'normal',      18.5, 25.0),
    (7, 'yes', 'overweight',  25.0, 30.0),
    (8, 'yes', 'obese',       30.0, NULL);
