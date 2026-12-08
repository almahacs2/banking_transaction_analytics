/*
=============================================================
Banking Transaction Analytics | ANSWER KEY | Phase 4: risk rules
=============================================================
Creates:
    Banking.Rule_* tables         one table per rule output
    Banking.Fraud_Alerts          one row per (transaction, rule that fired)
    Banking.Fraud_Scores          risk score table per transaction (sum of points)
    Banking.usp_Run_Fraud_Rules   truncates and populates all rule tables, alerts, and scores
*/

USE BankingAnalyticsDB;


-- Drop existing tables if re-running
IF OBJECT_ID('Banking.Fraud_Scores', 'U')           IS NOT NULL DROP TABLE Banking.Fraud_Scores;
IF OBJECT_ID('Banking.Fraud_Alerts', 'U')           IS NOT NULL DROP TABLE Banking.Fraud_Alerts;
IF OBJECT_ID('Banking.Rule_Velocity', 'U')          IS NOT NULL DROP TABLE Banking.Rule_Velocity;
IF OBJECT_ID('Banking.Rule_AmountSpike', 'U')       IS NOT NULL DROP TABLE Banking.Rule_AmountSpike;
IF OBJECT_ID('Banking.Rule_Structuring', 'U')       IS NOT NULL DROP TABLE Banking.Rule_Structuring;
IF OBJECT_ID('Banking.Rule_ImpossibleTravel', 'U')  IS NOT NULL DROP TABLE Banking.Rule_ImpossibleTravel;
IF OBJECT_ID('Banking.Rule_DormantSpike', 'U')      IS NOT NULL DROP TABLE Banking.Rule_DormantSpike;
IF OBJECT_ID('Banking.Rule_NightActivity', 'U')     IS NOT NULL DROP TABLE Banking.Rule_NightActivity;
GO
-- Create individual Rule Tables
CREATE TABLE Banking.Rule_Velocity (
    TxnID      INT NOT NULL,
    RuleName   VARCHAR(30) NOT NULL,
    RiskPoints INT NOT NULL
);

CREATE TABLE Banking.Rule_AmountSpike (
    TxnID      INT NOT NULL,
    RuleName   VARCHAR(30) NOT NULL,
    RiskPoints INT NOT NULL
);

CREATE TABLE Banking.Rule_Structuring (
    TxnID      INT NOT NULL,
    RuleName   VARCHAR(30) NOT NULL,
    RiskPoints INT NOT NULL
);

CREATE TABLE Banking.Rule_ImpossibleTravel (
    TxnID      INT NOT NULL,
    RuleName   VARCHAR(30) NOT NULL,
    RiskPoints INT NOT NULL
);

CREATE TABLE Banking.Rule_DormantSpike (
    TxnID      INT NOT NULL,
    RuleName   VARCHAR(30) NOT NULL,
    RiskPoints INT NOT NULL
);

CREATE TABLE Banking.Rule_NightActivity (
    TxnID      INT NOT NULL,
    RuleName   VARCHAR(30) NOT NULL,
    RiskPoints INT NOT NULL
);
GO

-- Create Master Fraud Alerts Table
CREATE TABLE Banking.Fraud_Alerts (
    AlertID    INT IDENTITY(1,1) PRIMARY KEY,
    TxnID      INT NOT NULL,
    RuleName   VARCHAR(30) NOT NULL,
    RiskPoints INT NOT NULL,
    RunDate    DATETIME2(0) NOT NULL DEFAULT SYSDATETIME(),
    CONSTRAINT FK_alerts_transactions FOREIGN KEY (TxnID) REFERENCES Banking.Transactions (TxnID)
);
GO

-- Create Fraud Scores Table 
CREATE TABLE Banking.Fraud_Scores (
    TxnID          INT PRIMARY KEY,
    RiskScore      INT NOT NULL,
    RulesCount     INT NOT NULL,
    RulesTriggered VARCHAR(MAX) NOT NULL,
    RiskLevel      VARCHAR(10) NOT NULL,
    CONSTRAINT FK_scores_transactions FOREIGN KEY (TxnID) REFERENCES Banking.Transactions (TxnID)
);
GO


/* ------------------------------------------------------------
    re-run all rules and populate tables
   ------------------------------------------------------------ */

    -- 1. Clear out existing data
    TRUNCATE TABLE Banking.Rule_Velocity;
    TRUNCATE TABLE Banking.Rule_AmountSpike;
    TRUNCATE TABLE Banking.Rule_Structuring;
    TRUNCATE TABLE Banking.Rule_ImpossibleTravel;
    TRUNCATE TABLE Banking.Rule_DormantSpike;
    TRUNCATE TABLE Banking.Rule_NightActivity;
    TRUNCATE TABLE Banking.Fraud_Alerts;
    TRUNCATE TABLE Banking.Fraud_Scores ;

    -- 2. Populate Rule 1: Velocity (30 points)
    
    WITH T AS (
        SELECT TxnID, TxnDate,
               LAG(TxnDate, 2)  OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Prev2,
               LAG(TxnDate, 1)  OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Prev1,
               LEAD(TxnDate, 1) OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Next1,
               LEAD(TxnDate, 2) OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Next2
        FROM Banking.Transactions
    )
    INSERT INTO Banking.Rule_Velocity (TxnID, RuleName, RiskPoints)
    SELECT TxnID, 'Velocity', 30
    FROM T
    WHERE TxnDate <= DATEADD(MINUTE, 10, Prev2)
       OR Next1   <= DATEADD(MINUTE, 10, Prev1)
       OR Next2   <= DATEADD(MINUTE, 10, TxnDate);

    -- 3. Populate Rule 2: AmountSpike (25 points)
    
    WITH T AS (
        SELECT TxnID, Amount,
               AVG(Amount * 1.0) OVER (PARTITION BY AccountID, TxnType ORDER BY TxnDate, TxnID
                                       ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS AvgBefore,
               COUNT(*)          OVER (PARTITION BY AccountID, TxnType ORDER BY TxnDate, TxnID
                                       ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS CntBefore
        FROM Banking.Transactions
        WHERE TxnType IN ('Purchase', 'Withdrawal', 'Transfer')
    ) 
    INSERT INTO Banking.Rule_AmountSpike (TxnID, RuleName, RiskPoints)
    SELECT TxnID, 'AmountSpike', 25
    FROM T
    WHERE CntBefore >= 5
      AND Amount > 5 * AvgBefore;

    -- 4. Populate Rule 3: Structuring (40 points)
    
    WITH D AS (
        SELECT TxnID, TxnDate,
               LAG(TxnDate, 2)  OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Prev2,
               LAG(TxnDate, 1)  OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Prev1,
               LEAD(TxnDate, 1) OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Next1,
               LEAD(TxnDate, 2) OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS Next2
        FROM Banking.Transactions
        WHERE TxnType = 'Deposit'
          AND Amount BETWEEN 9000 AND 9999
    )
    INSERT INTO Banking.Rule_Structuring (TxnID, RuleName, RiskPoints)
    SELECT TxnID, 'Structuring', 40
    FROM D
    WHERE TxnDate <= DATEADD(DAY, 7, Prev2)
       OR Next1   <= DATEADD(DAY, 7, Prev1)
       OR Next2   <= DATEADD(DAY, 7, TxnDate);

    -- 5. Populate Rule 4: ImpossibleTravel (50 points)
    
    WITH T AS (
        SELECT TxnID, TxnDate, Country,
               LAG(Country) OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS PrevCountry,
               LAG(TxnDate) OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS PrevDate
        FROM Banking.Transactions
    )
    INSERT INTO Banking.Rule_ImpossibleTravel (TxnID, RuleName, RiskPoints)
    SELECT TxnID, 'ImpossibleTravel', 50
    FROM T
    WHERE Country <> PrevCountry
      AND TxnDate <= DATEADD(MINUTE, 60, PrevDate);

    -- 6. Populate Rule 5: DormantSpike (35 points)
    
    WITH T AS (
        SELECT TxnID, TxnDate, Amount,
               LAG(TxnDate) OVER (PARTITION BY AccountID ORDER BY TxnDate, TxnID) AS PrevDate
        FROM Banking.Transactions
    )
    INSERT INTO Banking.Rule_DormantSpike (TxnID, RuleName, RiskPoints)
    SELECT TxnID, 'DormantSpike', 35
    FROM T
    WHERE Amount > 5000
      AND PrevDate IS NOT NULL
      AND PrevDate < DATEADD(MONTH, -6, TxnDate);

    -- 7. Populate Rule 6: NightActivity (15 points)
    INSERT INTO Banking.Rule_NightActivity (TxnID, RuleName, RiskPoints)
    SELECT TxnID, 'NightActivity', 15
    FROM Banking.Transactions
    WHERE TxnType <> 'Deposit'
      And Amount >= 1000
      AND DATEPART(HOUR, TxnDate) BETWEEN 1 AND 4;

    -- 8. Combine into Fraud_Alerts table
    INSERT INTO Banking.Fraud_Alerts (TxnID, RuleName, RiskPoints)
    SELECT TxnID, RuleName, RiskPoints FROM Banking.Rule_Velocity
    UNION ALL
    SELECT TxnID, RuleName, RiskPoints FROM Banking.Rule_AmountSpike
    UNION ALL
    SELECT TxnID, RuleName, RiskPoints FROM Banking.Rule_Structuring
    UNION ALL
    SELECT TxnID, RuleName, RiskPoints FROM Banking.Rule_ImpossibleTravel
    UNION ALL
    SELECT TxnID, RuleName, RiskPoints FROM Banking.Rule_DormantSpike
    UNION ALL
    SELECT TxnID, RuleName, RiskPoints FROM Banking.Rule_NightActivity;


     -- 9. Populate Fraud_Scores table
    INSERT INTO Banking.Fraud_Scores (TxnID, RiskScore, RulesCount, RulesTriggered, RiskLevel)
    SELECT
        TxnID,
        SUM(RiskPoints)             AS RiskScore,
        COUNT(*)                    AS RulesCount,
        STRING_AGG(RuleName, ', ')  AS RulesTriggered,
        CASE WHEN SUM(RiskPoints) >= 50 THEN 'High'
             WHEN SUM(RiskPoints) >= 30 THEN 'Medium'
             ELSE 'Low' END         AS RiskLevel
    FROM Banking.Fraud_Alerts
    GROUP BY TxnID;

GO


-- Highest-risk alerts (queried from the new Fraud_Scores table)
SELECT TOP 20
    s.TxnID, t.AccountID, t.TxnDate, t.Amount, t.TxnType, t.Country,
    s.RiskScore, s.RiskLevel, s.RulesTriggered
FROM Banking.Fraud_Scores s
JOIN Banking.Transactions t ON t.TxnID = s.TxnID
ORDER BY s.RiskScore DESC, t.TxnDate;
GO