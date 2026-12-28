-- Select the database
USE HRAnalytics;
GO

-- Import the tab-separated employment file
-- Update the file paths to match your local dataset location.
BULK INSERT dbo.RawEmployment
FROM 'E:\HR_Analytics_Project\data\raw\Status Employment by Agency and SubAgency_202503_and_202409.txt'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDTERMINATOR = '\t',
    ROWTERMINATOR = '0x0a',
    CODEPAGE = '65001'
);

-- Import the pipe-separated separations file
-- Update the file paths to match your local dataset location.
BULK INSERT dbo.RawSeparations
FROM 'E:\HR_Analytics_Project\data\raw\March_2025_Separations.txt'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDTERMINATOR = '|',
    FIELDQUOTE = '"',
    ROWTERMINATOR = '0x0d0a',
    CODEPAGE = '65001',
    TABLOCK
);

-- Preview the imported employment records
SELECT TOP 10 *
FROM dbo.RawEmployment;

-- Preview the imported separation records
SELECT TOP 10 *
FROM dbo.RawSeparations;

-- Count the imported employment records
SELECT COUNT(*) AS TotalEmploymentRecords
FROM dbo.RawEmployment;

-- Count the imported separation records
SELECT COUNT(*) AS TotalSeparationRecords
FROM dbo.RawSeparations;