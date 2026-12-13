-- P4 (Day 13): Analysis queries on data/warehouse/insurance.sqlite
-- Comment the exact row count under each query after running against a fresh load.

PRAGMA foreign_keys = ON;

-- 1. SELECT with WHERE and GROUP BY
--    Obese policies (bmi >= 30) count and average charges by region_id
SELECT
    region_id,
    COUNT(*)                 AS n_obese_policies,
    ROUND(AVG(charges), 2)   AS avg_obese_charges,
    ROUND(SUM(charges), 2)   AS total_obese_charges
FROM policy
WHERE bmi >= 30
GROUP BY region_id
ORDER BY avg_obese_charges DESC;
-- Row count: <verify on fresh load; expected 4>


-- 2. Multi-table JOIN (policy -> region -> risk_profile)
--    Average charges by region, smoker status, and BMI band
--    Join check: SUM(n_policies) across all rows should equal 1,337 (0 orphans)
SELECT
    r.region_name,
    rp.smoker,
    rp.bmi_band,
    COUNT(*)                 AS n_policies,
    ROUND(AVG(p.charges), 2) AS avg_charges,
    ROUND(MIN(p.charges), 2) AS min_charges,
    ROUND(MAX(p.charges), 2) AS max_charges
FROM policy AS p
INNER JOIN region       AS r  ON p.region_id = r.region_id
INNER JOIN risk_profile AS rp ON p.risk_id   = rp.risk_id
GROUP BY r.region_name, rp.smoker, rp.bmi_band
ORDER BY rp.smoker DESC, avg_charges DESC;
-- Row count: <verify on fresh load; up to 32 (4 regions x 8 risk profiles)>


-- 3. Subquery
--    Regions whose mean charge exceeds the overall portfolio mean
SELECT
    r.region_name,
    COUNT(*)                 AS n_policies,
    ROUND(AVG(p.charges), 2) AS region_avg_charges
FROM policy AS p
INNER JOIN region AS r ON p.region_id = r.region_id
GROUP BY r.region_name
HAVING AVG(p.charges) > (
    SELECT AVG(charges)
    FROM policy
)
ORDER BY region_avg_charges DESC;
-- Row count: <verify on fresh load>


-- 4. VIEW (v_region_risk_summary: region, risk_profile, mean charges, n_policies)
DROP VIEW IF EXISTS v_region_risk_summary;

CREATE VIEW v_region_risk_summary AS
SELECT
    r.region_name,
    r.us_zone,
    rp.smoker,
    rp.bmi_band,
    COUNT(*)                 AS n_policies,
    ROUND(AVG(p.age), 1)     AS avg_age,
    ROUND(AVG(p.bmi), 2)     AS avg_bmi,
    ROUND(AVG(p.charges), 2) AS avg_charges,
    ROUND(SUM(p.charges), 2) AS total_charges
FROM policy AS p
INNER JOIN region       AS r  ON p.region_id = r.region_id
INNER JOIN risk_profile AS rp ON p.risk_id   = rp.risk_id
GROUP BY r.region_name, r.us_zone, rp.smoker, rp.bmi_band;

SELECT *
FROM v_region_risk_summary
ORDER BY smoker DESC, avg_charges DESC;
-- Row count (SELECT * FROM v_region_risk_summary): <verify on fresh load; up to 32>
