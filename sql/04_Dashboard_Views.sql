-- Select the database
USE HRAnalytics;
GO

-- Create the matched headcount view
CREATE OR ALTER VIEW dbo.vw_Headcount AS
SELECT
    -- Create the combined agency key
    CONCAT(AgencyCode, ':', SubAgencyCode) AS AgencyKey,
    AgencyCode,

    -- Use the latest agency and sub-agency names
    MAX(CASE WHEN SnapshotMonth = 202503 THEN AgencyName END) AS AgencyName,
    SubAgencyCode,
    MAX(CASE WHEN SnapshotMonth = 202503 THEN SubAgencyName END) AS SubAgencyName,

    -- Get starting and ending headcounts
    MAX(CASE WHEN SnapshotMonth = 202409 THEN EmployeeCount END) AS StartingHeadcount,
    MAX(CASE WHEN SnapshotMonth = 202503 THEN EmployeeCount END) AS EndingHeadcount,

    -- Calculate average headcount
    CAST(SUM(EmployeeCount) / 2.0 AS DECIMAL(20,2)) AS AverageHeadcount
FROM dbo.vw_EmploymentClean

-- Keep valid agency codes and positive headcounts
WHERE SnapshotMonth IN (202409, 202503)
    AND EmployeeCount > 0
    AND LEN(AgencyCode) = 2
    AND LEN(SubAgencyCode) = 4
GROUP BY AgencyCode, SubAgencyCode
HAVING COUNT(*) = 2 AND COUNT(DISTINCT SnapshotMonth) = 2;
GO

-- Preview the headcount view
SELECT TOP 10 * FROM dbo.vw_Headcount
ORDER BY AgencyCode, SubAgencyCode;

-- Check matched agencies and total headcounts
SELECT COUNT(*) AS MatchedSubAgencies,
       COUNT(DISTINCT AgencyCode) AS MatchedAgencies,
       SUM(StartingHeadcount) AS StartingHeadcount,
       SUM(EndingHeadcount) AS EndingHeadcount,
       CAST(SUM(AverageHeadcount) AS DECIMAL(20,2)) AS AverageHeadcount
FROM dbo.vw_Headcount;
GO

-- Create the dashboard separations view
CREATE OR ALTER VIEW dbo.vw_DashboardSeparations AS
SELECT s.*,

       -- Count voluntary quits
       CASE WHEN s.SeparationCode = 'SC' THEN s.SeparationCount ELSE 0 END AS VoluntaryQuitCount,

       -- Group separation reasons
       CASE
           WHEN s.SeparationCode IN ('SA', 'SB') THEN 'Transfer out'
           WHEN s.SeparationCode = 'SC' THEN 'Voluntary quit'
           WHEN s.SeparationCode IN ('SD', 'SE', 'SF', 'SG') THEN 'Retirement'
           ELSE 'Other separation'
       END AS SeparationGroup,

       -- Estimate replacement cost at 30% of known annual salary
       CASE
           WHEN s.SeparationCode = 'SC' AND s.AnnualSalary IS NOT NULL
           THEN CAST(s.AnnualSalary * s.SeparationCount * 0.30 AS DECIMAL(18,2))
           ELSE NULL
       END AS EstimatedReplacementCost
FROM dbo.vw_SeparationsClean s

-- Keep separations from matched sub-agencies
INNER JOIN dbo.vw_Headcount h ON s.AgencyKey = h.AgencyKey

-- Filter October 2024 to March 2025
WHERE s.SeparationMonth >= '20241001' AND s.SeparationMonth < '20250401';
GO

-- Preview the dashboard records
SELECT TOP 10 * FROM dbo.vw_DashboardSeparations;

-- Count separations by month
SELECT SeparationMonth,
       SUM(SeparationCount) AS TotalSeparations
FROM dbo.vw_DashboardSeparations
GROUP BY SeparationMonth
ORDER BY SeparationMonth;

-- Count separations without matched headcount
SELECT COALESCE(SUM(s.SeparationCount), 0) AS UnmatchedSeparations
FROM dbo.vw_SeparationsClean s
LEFT JOIN dbo.vw_Headcount h ON s.AgencyKey = h.AgencyKey
WHERE s.SeparationMonth >= '20241001'
    AND s.SeparationMonth < '20250401'
    AND h.AgencyKey IS NULL;

-- Count all matched separations
SELECT SUM(SeparationCount) AS MatchedSeparations
FROM dbo.vw_DashboardSeparations;
