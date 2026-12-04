--Creating the table --

DROP TABLE IF EXISTS raw_appointments;

CREATE TABLE raw_appointments (
    patient_id       NUMERIC,
    appointment_id   BIGINT,
    gender           VARCHAR(10),
    scheduled_day    TIMESTAMPTZ,
    appointment_day  TIMESTAMPTZ,
    age              INT,
    neighbourhood    TEXT,
    scholarship      INT,
    hipertension     INT,
    diabetes         INT,
    alcoholism       INT,
    handcap          INT,
    sms_received     INT,
    no_show          VARCHAR(10)
);


-- After importing the csv file into the database verifying the data before cleaning -- 

-- 1. Total rows imported 
SELECT COUNT(*) AS total_rows FROM raw_appointments;

-- 2. Check for duplicate appointment_ids
SELECT COUNT(*) - COUNT(DISTINCT appointment_id) AS duplicate_appointments
FROM raw_appointments;

-- 3. Check impossible ages
SELECT
    MIN(age) AS min_age,
    MAX(age) AS max_age,
    COUNT(*) FILTER (WHERE age < 0 OR age > 100) AS unusual_age_rows
FROM raw_appointments;

-- 4. Check appointments scheduled after the appointment date
SELECT COUNT(*) AS negative_wait_rows
FROM raw_appointments
WHERE appointment_day::DATE < scheduled_day::DATE;

-- 5. Distinct values in no_show and sms_received
SELECT no_show, COUNT(*) AS Total
FROM raw_appointments
GROUP BY no_show;

SELECT sms_received, COUNT(*) AS Total
FROM raw_appointments
GROUP BY sms_received;


-- Creating a cleaned view -- 

CREATE OR REPLACE VIEW clean_appointments AS
WITH deduped AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY appointment_id
            ORDER BY appointment_day DESC
        ) AS rn
    FROM raw_appointments
)
SELECT
    patient_id::BIGINT AS patient_id,
    appointment_id,
    gender,
    scheduled_day::DATE AS scheduled_date,
    appointment_day::DATE AS appointment_date,
    (appointment_day::DATE - scheduled_day::DATE) AS wait_days,
    CASE
        WHEN (appointment_day::DATE - scheduled_day::DATE) = 0 THEN '01. Same Day (0)'
        WHEN (appointment_day::DATE - scheduled_day::DATE) BETWEEN 1 AND 7 THEN '02. 1-7 Days'
        WHEN (appointment_day::DATE - scheduled_day::DATE) BETWEEN 8 AND 14 THEN '03. 8-14 Days'
        ELSE '04. 15+ Days'
    END AS wait_bucket,
    age,
    CASE
        WHEN age < 18 THEN '01. Child/Teen (0-17)'
        WHEN age BETWEEN 18 AND 35 THEN '02. Young Adult (18-35)'
        WHEN age BETWEEN 36 AND 59 THEN '03. Middle Age (36-59)'
        ELSE '04. Senior (60+)'
    END AS age_group,
    TRIM(neighbourhood) AS neighbourhood,
    TO_CHAR(appointment_day::DATE, 'Dy') AS day_of_week,
    EXTRACT(ISODOW FROM appointment_day::DATE)::INT AS day_num,
    scholarship,
    hipertension AS hypertension,
    diabetes,
    alcoholism,
    handcap AS handicap,
    sms_received,
    CASE
        WHEN UPPER(TRIM(no_show)) = 'YES' THEN 1
        ELSE 0
    END AS is_no_show,
    UPPER(TRIM(no_show)) AS no_show_flag
FROM deduped
WHERE rn = 1
  AND age BETWEEN 0 AND 100
  AND appointment_day::DATE >= scheduled_day::DATE;


-- Analysis --

-- 1. Overall Baseline No-Show rate
SELECT
    COUNT(*) AS total_appointments,
    SUM(is_no_show) AS total_no_shows,
    ROUND(100.0 * AVG(is_no_show), 2) AS no_show_rate_pct
FROM clean_appointments;

--2. No-Show Rate by Wait Time
SELECT
    wait_bucket,
    COUNT(*) AS appointments,
    SUM(is_no_show) AS no_shows,
    ROUND(AVG(wait_days), 1) AS avg_wait_days,
    ROUND(100.0 * AVG(is_no_show), 2) AS no_show_rate_pct
FROM clean_appointments
GROUP BY wait_bucket
ORDER BY wait_bucket;

--3. No-Show Rate by Day of Week
SELECT
    day_num,
    day_of_week,
    COUNT(*) AS appointments,
    SUM(is_no_show) AS no_shows,
    ROUND(100.0 * AVG(is_no_show), 2) AS no_show_rate_pct
FROM clean_appointments
GROUP BY day_num, day_of_week
ORDER BY day_num;

--4. The SMS Reminder Check
-- Overall SMS comparison 
SELECT
    sms_received,
    COUNT(*) AS appointments,
    ROUND(AVG(wait_days), 1) AS avg_wait_days,
    ROUND(100.0 * AVG(is_no_show), 2) AS no_show_rate_pct
FROM clean_appointments
GROUP BY sms_received
ORDER BY sms_received;

-- Controlled by wait_bucket
SELECT
    wait_bucket,
    sms_received,
    COUNT(*) AS appointments,
    ROUND(100.0 * AVG(is_no_show), 2) AS no_show_rate_pct
FROM clean_appointments
GROUP BY wait_bucket, sms_received
ORDER BY wait_bucket, sms_received;

--5. Top Neighborhoods & Repeat No-Show Patients
-- Neighborhoods with at least 500 appointments, ranked by highest no-show rate
SELECT
    neighbourhood,
    COUNT(*) AS appointments,
    SUM(is_no_show) AS no_shows,
    ROUND(100.0 * AVG(is_no_show), 2) AS no_show_rate_pct
FROM clean_appointments
GROUP BY neighbourhood
HAVING COUNT(*) >= 500
ORDER BY no_show_rate_pct DESC
LIMIT 10;

-- Patients with 2 or more missed appointments
SELECT
    patient_id,
    COUNT(*) AS total_bookings,
    SUM(is_no_show) AS missed_visits,
    ROUND(100.0 * AVG(is_no_show), 2) AS personal_no_show_rate_pct
FROM clean_appointments
GROUP BY patient_id
HAVING SUM(is_no_show) >= 2
ORDER BY missed_visits DESC, total_bookings DESC
LIMIT 15;

