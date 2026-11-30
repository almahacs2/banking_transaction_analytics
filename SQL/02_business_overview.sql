Use BankingAnalyticsDB
/*How many transactions and how much money for each transaction
type? For each channel?*/

Select 
Txntype,
  COUNT (*)as Ttransactions,
  Sum (Amount) as Total_Valio

From Banking.Transactions
Group By Txntype;

--For each channel?

Select 
channel,
  COUNT (*)as Ttransactions,
  Sum (Amount) as Total_Valio

From Banking.Transactions
Group By channel;

/*What is the monthly number and value of transactions? Which month is
the busiest?*/

Select
  YEAR (TxnDate) AS YEARS,
  Month (TxnDate) As Months,
  Sum (Amount) as Total_Valio,
  Count ( *) as Transactions 
From Banking.Transactions
Group By YEAR (TxnDate) , Month (TxnDate) 
order by Total_Valio Desc ;

/*How did monthly value change compared with the previous month (percentage)?*/
With Monthly as 
( select
  YEAR (TxnDate) AS YEARS,
  Month (TxnDate) As Months,
  Sum (Amount) as Total_Valio
From Banking.Transactions
Group By YEAR (TxnDate) , Month (TxnDate))
    Select 
      Total_Valio,
      YEARS ,
      Months,
     Lag (Total_Valio) Over(Order By YEARS , Months ) As PREV_Valio,
     
   CONCAT(CAST( Round ((( Total_Valio - Lag (Total_Valio) Over(Order By YEARS , Months ))/ Lag (Total_Valio) Over(Order By YEARS , Months ))*100,1)As decimal(10,2)),'%') as MOM
     From Monthly

     /* Which weekday and which hour of the day are the busiest?*/
     Select
    DatePart (WEEKDAY,TxnDate)as Day,
    Count ( *) as Transactions 
From Banking.Transactions
Group By  DatePart (WEEKDAY,TxnDate) 
order by Day Desc ;
 --which hour of the day are the busiest?
 Select
    DatePart (hour,TxnDate)as hour,
    Count ( *) as Transactions 
From Banking.Transactions
Group By  DatePart (hour,TxnDate)
order by hour Desc ;

/*How many customers per city? How many accounts per customer?What share are savings accounts?*/

Select
    City,
    Count ( *) as  customers

From Banking.Customers
Group By  City ;

--How many accounts per customer?
With accounts as 
(
Select
    CustomerID,
    Count ( *) as  Totel_accounts
From Banking.Accounts
Group By  CustomerID)

Select 
    Totel_accounts,
    Count ( *) as customers 
From accounts
group by Totel_accounts

--What share are savings accounts?

Select
    Count ( *) as  A_Type
From Banking.Accounts
where AccountType = 'Savings'

/*What share of transactions happen outside Saudi Arabia? Which countries?*/

Select
    Count ( *) as  Country
From Banking.Transactions
where Country != 'SA'

--Which countries?
Select
 Country,
 Count ( *) as  Country
From Banking.Transactions
where Country != 'SA'
Group By Country

/*Which merchant categories receive the most spending (outgoing money only)?*/
Select
 MerchantCategory,
 Sum  (Amount) as  T_Amount
From Banking.Transactions
Where TxnType in ('Purchase','Withdrawal','Transfer')
Group By MerchantCategory
Order By T_Amount DESC


/*How many accounts receive a monthly salary? What is the average salary?*/
Select
AVG (Amount) as V_Amount,
    Count (Distinct AccountID) as  A_Type
From Banking.Transactions
where MerchantCategory = 'Salary'  

/* How many new accounts were opened each month in 2025?*/
Select
    Month (OpenDate) as Open_Date,
    Count ( AccountID) as  Account_N
From Banking.Accounts
Where OpenDate>= '2025-1-1'
group By Month (OpenDate)




