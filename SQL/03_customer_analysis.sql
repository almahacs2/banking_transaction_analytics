Use BankingAnalyticsDB
/*Who are the top 10 customers by total outgoing spending?*/
Select 
Top 10
C.CustomerID,
Concat (C.FirstName, ' ',C.LastName) as Customers,
C.City,
sum (T.Amount) Spend_per_c
From Banking.Transactions as T
left Join Banking.Accounts as A
on  T.AccountID = A.AccountID
left Join Banking.Customers as C
on A.CustomerID =C.CustomerID
where T.TxnType in ('Purchase','Transfer','Withdrawl')
Group By C.CustomerID,
Concat (FirstName, ' ', LastName) ,
City
Order By Spend_per_c desc


/*Split customers into 3 value tiers (High, Medium, Low). What share of
total spending comes from the top 20% of customers?*/

With Spinding as(
Select 
CustomerID,
sum (T.Amount) Spend_per_c
From Banking.Transactions as T
left Join Banking.Accounts as A
on  T.AccountID = A.AccountID
where T.TxnType in ('Purchase','Transfer','Withdrawl')
Group By A.CustomerID
)
,Tiers as ( 
Select 
CustomerID,
Spend_per_c,
NTILE (3) over (order By Spend_per_c Desc) as Tier
From Spinding
)

select 
CustomerID,
Spend_per_c,
Case Tier
When 1 Then 'High'
When 2 then 'Medium'
else 'Low' 
end segment 
From Tiers
/*What share of
total spending comes from the top 20% of customers?*/

with spending as (
select 
    a.CustomerID,
    sum (amount) spending_per_c
from banking.Transactions t
join Banking.Accounts a
ON a.AccountID  = t.AccountID 
WHERE    t.TxnType IN ('Purchase', 'Withdrawal', 'Transfer')
group by a.CustomerID
) ,
tiers as ( 
select * ,
    NTILE (5) over (order by spending_per_c desc) as tier 
from spending )

select 
    tier,
    sum(spending_per_c) total_spend_per_t , 
    sum(sum(spending_per_c)) over () total_spend , 
    cast(round((sum(spending_per_c) /sum(sum(spending_per_c)) 
    over ())*100,1  )as decimal (10,1) ) share_prct

from tiers 
group by tier ;


/*RFM-lite: For each customer calculate Recency (days since last
transaction up to 31 Dec 2025), Frequency (transaction count), and
Monetary (total spend). Assign segments: Champions, Loyal, At Risk,
Dormant.*/

With RFM as ( 
Select 
a.CustomerID,
Datediff (day, max(TxnDate), '2025-12-31') as Recency,
Count(*) as Frequency,
Sum (Amount) as Monetary
From Banking.Transactions as T
left join Banking.Accounts as A
on A.AccountID=T.AccountID
Group By a.CustomerID 
)
Select 
Case 
When Recency >= 90 Then 'Dormant'
When Frequency>= 5  and Monetary>=1000 then 'Champions'
When Frequency>= 2  and Monetary>=500 then 'Loyal'
else 'At Risk' 
end
,
Avg (Recency) AVG_Rec,
Avg (Monetary) AVG_Mon,
Avg (Frequency) AVG_Fre

From RFM
Group By 
Case 
When Recency >= 90 Then 'Dormant'
When Frequency>= 5  and Monetary>=1000 then 'Champions'
When Frequency>= 2  and Monetary>=500 then 'Loyal'
else 'At Risk' 
end
/* Which accounts had no transactions in the last 90 days? Last 180
days?*/

-- C4. Accounts with no transaction in the last 90 days / 180 days (as of 31 Dec 2025)
WITH LastTxn AS(
    SELECT a.AccountID, CAST(MAX(t.TxnDate) AS DATE) AS LastTxnDate
    FROM Banking.Accounts a
    LEFT JOIN Banking.Transactions t ON t.AccountID = a.AccountID
    GROUP BY a.AccountID
)
SELECT
    SUM(CASE WHEN LastTxnDate IS NULL OR DATEDIFF(DAY, LastTxnDate, '2025-12-31') > 90  THEN 1 ELSE 0 END) AS Inactive_90_Days,
    SUM(CASE WHEN LastTxnDate IS NULL OR DATEDIFF(DAY, LastTxnDate, '2025-12-31') > 180 THEN 1 ELSE 0 END) AS Inactive_180_Days
FROM LastTxn;
GO



/*Customers with more than one account: do they transact more than
customers with one?*/

-- C5. Customers with several accounts vs customers with one account
WITH CustomerActivity AS (
    SELECT
        c.CustomerID,
        COUNT(DISTINCT a.AccountID) AS Accounts,
        COUNT(t.TxnID)              AS Txns
    FROM Banking.Customers c
    JOIN Banking.Accounts a ON a.CustomerID = c.CustomerID
    LEFT JOIN Banking.Transactions t ON t.AccountID = a.AccountID
    GROUP BY c.CustomerID
)
SELECT
    CASE WHEN Accounts > 1 THEN 'Several accounts' ELSE 'One account' END AS CustomerGroup,
    COUNT(*)                       AS Customers,
    ROUND(AVG(Txns * 1.0), 1)      AS AvgTxnsPerCustomer
FROM CustomerActivity
GROUP BY CASE WHEN Accounts > 1 THEN 'Several accounts' ELSE 'One account' END;
GO