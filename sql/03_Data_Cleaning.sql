-- Select the database.
USE HRAnalytics;
GO

-- Check separation reporting months
SELECT EFDATE, COUNT(*) AS RecordCount
FROM dbo.RawSeparations
GROUP BY EFDATE
ORDER BY EFDATE;

-- Check employment reporting months
SELECT DATECODE, COUNT(*) AS RecordCount
FROM dbo.RawEmployment
GROUP BY DATECODE
ORDER BY DATECODE;

-- Check separation codes and reasons
SELECT DISTINCT SEP, SEPT
FROM dbo.RawSeparations
ORDER BY SEP;

-- Check missing or invalid values
WITH DataQuality AS (
    SELECT
        TRY_CONVERT(DECIMAL(12,2),
            NULLIF(TRIM(SALARY), '')) AS Salary,
        TRY_CONVERT(DECIMAL(10,2),
            NULLIF(TRIM(LOS), '')) AS ServiceYears,
        NULLIF(TRIM(WORKSCHT), '') AS WorkSchedule
    FROM dbo.RawSeparations
)
SELECT
    COUNT(*) AS TotalRecords,
    SUM(CASE WHEN Salary IS NULL OR Salary <= 0
        THEN 1 ELSE 0 END) AS MissingOrInvalidSalary,
    SUM(CASE WHEN ServiceYears IS NULL OR ServiceYears < 0
        THEN 1 ELSE 0 END) AS MissingOrInvalidService,
    SUM(CASE WHEN WorkSchedule IS NULL
        OR WorkSchedule IN ('NA', 'No Data Reported', 'REDACTED')
        THEN 1 ELSE 0 END) AS MissingWorkSchedule
FROM DataQuality;

-- Check privacy-suppressed employment records
SELECT AGY, AGYSUB, COUNT(*) AS Records
FROM dbo.RawEmployment
WHERE TRIM(AGY) IN ('10_OR_LESS', 'REDACTED')
   OR TRIM(AGYSUB) IN ('10_OR_LESS', 'REDACTED')
GROUP BY AGY, AGYSUB;

-- Check duplicate employment records by month and agency
SELECT DATECODE, AGY, AGYSUB,
       COUNT(*) AS Occurrences
FROM dbo.RawEmployment
GROUP BY DATECODE, AGY, AGYSUB
HAVING COUNT(*) > 1;

-- Keep separation rows because no unique employee ID is available
GO

-- Create the cleaned employment view
CREATE OR ALTER VIEW dbo.vw_EmploymentClean AS
SELECT
    -- Clean the month and agency details
    TRY_CONVERT(INT, DATECODE) AS SnapshotMonth,
    TRIM(AGY) AS AgencyCode,
    TRIM(AGYT) AS AgencyName,
    TRIM(AGYSUB) AS SubAgencyCode,
    TRIM(AGYSUBT) AS SubAgencyName,

    -- Convert employee count and salary to numbers
    TRY_CONVERT(BIGINT,
        NULLIF(TRIM(EMPCOUNT), ''))
        AS EmployeeCount,

    TRY_CONVERT(DECIMAL(12,2),
        NULLIF(TRIM(AVGSAL), ''))
        AS AverageSalary,

    -- Clean average years of service
    TRY_CONVERT(DECIMAL(10,2),
        NULLIF(TRIM(REPLACE(AVGLOS, CHAR(13), '')), ''))
        AS AverageServiceYears

FROM dbo.RawEmployment;
GO

-- Create the cleaned separations view
CREATE OR ALTER VIEW dbo.vw_SeparationsClean AS

-- Clean text and convert data types
WITH Cleaned AS (
    SELECT
        TRIM(AGY) AS AgencyCode,
        TRIM(AGYSUB) AS SubAgencyCode,
        TRIM(SEP) AS SeparationCode,

        COALESCE(NULLIF(TRIM(SEPT), ''),
            'Unknown') AS SeparationReason,

        -- Convert the reporting month to a date
        TRY_CONVERT(DATE,
            CONCAT(TRIM(EFDATE), '01'), 112)
            AS SeparationMonth,

        -- Replace blank categories with Unknown
        COALESCE(NULLIF(TRIM(AGELVLT), ''),
            'Unknown') AS AgeGroup,

        COALESCE(NULLIF(TRIM(OCCFAMT), ''),
            'Unknown') AS OccupationGroup,

        COALESCE(NULLIF(TRIM(WORKSCHT), ''),
            'Unknown') AS WorkSchedule,

        -- Convert numerical values safely.
        TRY_CONVERT(DECIMAL(12,2),
            NULLIF(TRIM(SALARY), '')) AS Salary,

        TRY_CONVERT(DECIMAL(10,2),
            NULLIF(TRIM(LOS), '')) AS ServiceYears,

        TRY_CONVERT(INT,
            NULLIF(TRIM([COUNT]), ''))
            AS SeparationCount

    FROM dbo.RawSeparations
)

SELECT
    -- Create a combined agency key
    CONCAT(AgencyCode, ':', SubAgencyCode)
        AS AgencyKey,

    AgencyCode,
    SubAgencyCode,
    SeparationCode,
    SeparationReason,
    SeparationMonth,
    AgeGroup,
    OccupationGroup,
    WorkSchedule,

    -- Keep valid salary and service values
    CASE
        WHEN Salary > 0 THEN Salary
        ELSE NULL
    END AS AnnualSalary,

    CASE
        WHEN ServiceYears >= 0 THEN ServiceYears
        ELSE NULL
    END AS YearsOfService,

    -- Create salary bands
    CASE
        WHEN Salary IS NULL OR Salary <= 0
            THEN 'Unknown'
        WHEN Salary < 50000 THEN 'Under $50k'
        WHEN Salary < 100000 THEN '$50k - $99k'
        WHEN Salary < 150000 THEN '$100k - $149k'
        ELSE '$150k and above'
    END AS SalaryBand,

    -- Create service bands
    CASE
        WHEN ServiceYears IS NULL
             OR ServiceYears < 0 THEN 'Unknown'
        WHEN ServiceYears < 1 THEN 'Under 1 year'
        WHEN ServiceYears < 5 THEN '1 - 4 years'
        WHEN ServiceYears < 10 THEN '5 - 9 years'
        ELSE '10 years and above'
    END AS ServiceBand,

    SeparationCount

FROM Cleaned

-- Exclude invalid dates and separation counts
WHERE SeparationMonth IS NOT NULL
    AND SeparationCount > 0;
GO

-- Preview the cleaned employment records
SELECT TOP 10 *
FROM dbo.vw_EmploymentClean;

-- Preview the cleaned separation records
SELECT TOP 10 *
FROM dbo.vw_SeparationsClean;

-- Compare raw and cleaned record counts
SELECT
    (SELECT COUNT(*) FROM dbo.RawEmployment) AS RawEmploymentRecords,
    (SELECT COUNT(*) FROM dbo.vw_EmploymentClean) AS CleanEmploymentRecords,
    (SELECT COUNT(*) FROM dbo.RawSeparations) AS RawSeparationRecords,
    (SELECT COUNT(*) FROM dbo.vw_SeparationsClean) AS CleanSeparationRecords;
