-- Select the database
USE HRAnalytics;
GO

-- Overall workforce turnover rate
WITH Workforce AS (
    SELECT SUM(AverageHeadcount) AS Headcount
    FROM dbo.vw_Headcount
),
Separations AS (
    SELECT SUM(SeparationCount) AS TotalSeparations,
           SUM(VoluntaryQuitCount) AS VoluntaryQuits
    FROM dbo.vw_DashboardSeparations
)
SELECT CAST(w.Headcount AS DECIMAL(12,2)) AS AverageHeadcount,
       COALESCE(s.TotalSeparations, 0) AS TotalSeparations,
       COALESCE(s.VoluntaryQuits, 0) AS VoluntaryQuits,
       CAST(100.0 * COALESCE(s.TotalSeparations, 0) / NULLIF(w.Headcount, 0) AS DECIMAL(10,2)) AS TurnoverRate,
       CAST(100.0 * COALESCE(s.VoluntaryQuits, 0) / NULLIF(w.Headcount, 0) AS DECIMAL(10,2)) AS VoluntaryQuitRate
FROM Workforce w
CROSS JOIN Separations s;
GO

-- Top 10 agencies by turnover rate
WITH Workforce AS (
    SELECT AgencyCode,
           MAX(AgencyName) AS AgencyName,
           SUM(AverageHeadcount) AS Headcount
    FROM dbo.vw_Headcount
    GROUP BY AgencyCode
),
Separations AS (
    SELECT AgencyCode,
           SUM(SeparationCount) AS TotalSeparations
    FROM dbo.vw_DashboardSeparations
    GROUP BY AgencyCode
),
AgencyRates AS (
    SELECT w.AgencyCode,
           w.AgencyName,
           CAST(w.Headcount AS DECIMAL(12,2)) AS Headcount,
           COALESCE(s.TotalSeparations, 0) AS TotalSeparations,
           CAST(100.0 * COALESCE(s.TotalSeparations, 0) / NULLIF(w.Headcount, 0) AS DECIMAL(10,2)) AS TurnoverRate
    FROM Workforce w
    LEFT JOIN Separations s ON w.AgencyCode = s.AgencyCode
    WHERE w.Headcount >= 500
)
SELECT TOP 10 DENSE_RANK() OVER (ORDER BY TurnoverRate DESC) AS TurnoverRank,
              *
FROM AgencyRates
ORDER BY TurnoverRate DESC, AgencyCode;
GO

-- Monthly separation trend
SELECT SeparationMonth,
       SUM(SeparationCount) AS TotalSeparations,
       SUM(VoluntaryQuitCount) AS VoluntaryQuits
FROM dbo.vw_DashboardSeparations
GROUP BY SeparationMonth
ORDER BY SeparationMonth;
GO

-- Separation reasons
SELECT SeparationGroup,
       SUM(SeparationCount) AS TotalSeparations
FROM dbo.vw_DashboardSeparations
GROUP BY SeparationGroup
ORDER BY TotalSeparations DESC;
GO

-- Detailed separation reasons
SELECT SeparationReason,
       SUM(SeparationCount) AS TotalSeparations
FROM dbo.vw_DashboardSeparations
GROUP BY SeparationReason
ORDER BY TotalSeparations DESC;
GO

-- Voluntary quits by age group
SELECT AgeGroup,
       SUM(SeparationCount) AS TotalSeparations,
       SUM(VoluntaryQuitCount) AS VoluntaryQuits
FROM dbo.vw_DashboardSeparations
GROUP BY AgeGroup
ORDER BY VoluntaryQuits DESC;
GO

-- Voluntary quits by length of service
SELECT ServiceBand,
       SUM(SeparationCount) AS TotalSeparations,
       SUM(VoluntaryQuitCount) AS VoluntaryQuits
FROM dbo.vw_DashboardSeparations
GROUP BY ServiceBand
ORDER BY VoluntaryQuits DESC;
GO

-- Voluntary quits by salary level
SELECT SalaryBand,
       SUM(SeparationCount) AS TotalSeparations,
       SUM(VoluntaryQuitCount) AS VoluntaryQuits
FROM dbo.vw_DashboardSeparations
GROUP BY SalaryBand
ORDER BY VoluntaryQuits DESC;
GO

-- Top 10 occupational groups by voluntary quits
SELECT TOP 10 OccupationGroup,
              SUM(VoluntaryQuitCount) AS VoluntaryQuits
FROM dbo.vw_DashboardSeparations
GROUP BY OccupationGroup
ORDER BY VoluntaryQuits DESC;
GO

-- Voluntary quits by work schedule
SELECT WorkSchedule,
       SUM(SeparationCount) AS TotalSeparations,
       SUM(VoluntaryQuitCount) AS VoluntaryQuits
FROM dbo.vw_DashboardSeparations
GROUP BY WorkSchedule
ORDER BY VoluntaryQuits DESC;
GO

-- Overall estimated replacement cost
SELECT SUM(VoluntaryQuitCount) AS TotalVoluntaryQuits,
       SUM(CASE
           WHEN SeparationCode = 'SC' AND AnnualSalary IS NOT NULL
           THEN SeparationCount
           ELSE 0
       END) AS QuitsWithKnownSalary,
       CAST(SUM(EstimatedReplacementCost) AS DECIMAL(20,2)) AS TotalEstimatedReplacementCost
FROM dbo.vw_DashboardSeparations;
GO

-- Estimated replacement cost by agency
WITH AgencyCosts AS (
    SELECT AgencyCode,
           SUM(VoluntaryQuitCount) AS VoluntaryQuits,
           SUM(EstimatedReplacementCost) AS EstimatedReplacementCost
    FROM dbo.vw_DashboardSeparations
    GROUP BY AgencyCode
),
AgencyNames AS (
    SELECT AgencyCode, MAX(AgencyName) AS AgencyName
    FROM dbo.vw_Headcount
    GROUP BY AgencyCode
)
SELECT TOP 10 h.AgencyName,
              s.VoluntaryQuits,
              CAST(s.EstimatedReplacementCost AS DECIMAL(20,2)) AS EstimatedReplacementCost
FROM AgencyCosts s
INNER JOIN AgencyNames h ON s.AgencyCode = h.AgencyCode
ORDER BY EstimatedReplacementCost DESC;
GO

-- Potential savings scenario
SELECT CAST(SUM(EstimatedReplacementCost) AS DECIMAL(20,2)) AS CurrentEstimatedCost,
       CAST(SUM(EstimatedReplacementCost) * 0.10 AS DECIMAL(20,2)) AS PotentialSavings,
       CAST(SUM(EstimatedReplacementCost) * 0.90 AS DECIMAL(20,2)) AS RemainingEstimatedCost
FROM dbo.vw_DashboardSeparations;
GO