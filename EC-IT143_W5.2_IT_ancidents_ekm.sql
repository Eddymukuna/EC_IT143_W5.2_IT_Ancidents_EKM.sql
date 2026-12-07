/* ============================================================================
   Course:      IT 143 - Relational Database Foundations
   Assignment:  5.2 Final Project: My Communities Analysis - Create Answers
   File Name:   EC_IT143_W5.2_IT_Incidents_EKM.sql
   Author:      Eddy Kalala Mukuna (EKM)
   Date:        December 2026
   Database:    EC_IT143_DA
   Overview:    Translates four analytical questions (including at least one
                peer-authored question) for the IT Incident Management
                community dataset into well-formatted T-SQL queries using the
                Answer-Focused Approach.
   ============================================================================ */

USE EC_IT143_DA;
GO

/* ----------------------------------------------------------------------------
   Question 1 (Moderate - Aggregation & Filtering)
   Question:    Which servers have logged the highest number of critical or high-
                severity incidents, and what is their average resolution time?
   Author:      Eddy Kalala Mukuna
   Approach:    Filter to high/critical incidents, group by ServerName, count
                incidents, calculate average resolution time, and order from
                highest incident volume to lowest.
   ---------------------------------------------------------------------------- */
SELECT
    ServerName,
    COUNT(*) AS IncidentCount,
    AVG(CAST(ResolutionMinutes AS DECIMAL(10, 2))) AS AvgResolutionMinutes
FROM dbo.IT_Incidents
WHERE Severity IN ('Critical', 'High')
GROUP BY ServerName
ORDER BY
    IncidentCount DESC,
    AvgResolutionMinutes DESC;
GO

/* ----------------------------------------------------------------------------
   Question 2 (Moderate - SLA Compliance Rate)
   Question:    What percentage of resolved incidents met their SLA target within
                each priority or severity tier?
   Author:      [Classmate Name from 4.3 Collaboration Corner]
   Approach:    Use conditional aggregation (CASE WHEN) to count incidents resolved
                within SLA vs. total resolved incidents per Severity level.
   ---------------------------------------------------------------------------- */
SELECT
    Severity,
    COUNT(*) AS TotalResolvedIncidents,
    SUM(CASE WHEN ResolutionMinutes <= SlaTargetMinutes THEN 1 ELSE 0 END) AS WithinSlaCount,
    CAST(
        100.0 * SUM(CASE WHEN ResolutionMinutes <= SlaTargetMinutes THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(5, 2)
    ) AS SlaCompliancePct
FROM dbo.IT_Incidents
WHERE ResolutionMinutes IS NOT NULL
  AND SlaTargetMinutes > 0
GROUP BY Severity
ORDER BY SlaCompliancePct ASC;
GO

/* ----------------------------------------------------------------------------
   Question 3 (Increased Complexity - Monthly Trend & Period Comparison)
   Question:    How has monthly incident volume changed over time, and how does
                each month compare to the previous month?
   Author:      Eddy Kalala Mukuna
   Approach:    Aggregate incidents by calendar month, then apply LAG() to
                compute the month-over-month change in incident count.
   ---------------------------------------------------------------------------- */
WITH MonthlyIncidents AS (
    SELECT
        DATEFROMPARTS(YEAR(IncidentDate), MONTH(IncidentDate), 1) AS IncidentMonth,
        COUNT(*) AS IncidentCount
    FROM dbo.IT_Incidents
    GROUP BY
        YEAR(IncidentDate),
        MONTH(IncidentDate)
)
SELECT
    IncidentMonth,
    IncidentCount,
    LAG(IncidentCount) OVER (ORDER BY IncidentMonth) AS PreviousMonthCount,
    IncidentCount - LAG(IncidentCount) OVER (ORDER BY IncidentMonth) AS MonthOverMonthDelta
FROM MonthlyIncidents
ORDER BY IncidentMonth;
GO

/* ----------------------------------------------------------------------------
   Question 4 (Increased Complexity - Top Bottleneck per Category)
   Question:    Within each incident category or assignment group, which server
                or issue type accounts for the most total downtime minutes?
   Author:      Eddy Kalala Mukuna
   Approach:    Sum downtime by category and server, rank servers inside each
                category using ROW_NUMBER(), and return the #1 driver per category.
   ---------------------------------------------------------------------------- */
WITH RankedDrivers AS (
    SELECT
        Category,
        ServerName,
        SUM(ISNULL(ResolutionMinutes, 0)) AS TotalDowntimeMinutes,
        ROW_NUMBER() OVER (
            PARTITION BY Category
            ORDER BY SUM(ISNULL(ResolutionMinutes, 0)) DESC, ServerName ASC
        ) AS CategoryRank
    FROM dbo.IT_Incidents
    GROUP BY
        Category,
        ServerName
)
SELECT
    Category,
    ServerName AS TopDowntimeDriver,
    TotalDowntimeMinutes
FROM RankedDrivers
WHERE CategoryRank = 1
ORDER BY TotalDowntimeMinutes DESC;
GO