USE BankingAnalyticsDB;
/*  How many customers, accounts, and transactions are there? What is the date range?  */

Select 
(Select Count (* )from Banking.Customers) as customers,
(Select Count (* )from Banking.Accounts) asaccounts,
(Select Count (* )from Banking.Transactions) transactions,
(Select MIN (TxnDate)from Banking.Transactions)as First_TXN,
(Select MAX (TxnDate)from Banking.Transactions)as Last_TXn;

/*What are the distinct values of TxnType , Channel , Country , MerchantCategory , and AccountType ?*/
Select DISTINCT TxnType From Banking.Transactions

Select DISTINCT Channel From Banking.Transactions

Select DISTINCT Country From Banking.Transactions

Select DISTINCT MerchantCategory  From Banking.Transactions

Select DISTINCT AccountType From Banking.Accounts

/*Are there NULL values in any column? Are there duplicate IDs? ?*/

select 
(select sum ( CASE When CustomerID is Null Then 1 Else 0 end )) as CustomerID_Null,
(select sum ( CASE   When FirstName is Null Then 1 Else 0 end)) as FirstName_Null,
(select sum ( CASE   When LastName is Null Then 1 Else 0 end)) as LastName_Null,
(select sum ( CASE   When City is Null Then 1 Else 0 end)) as City_Null,
(select sum ( CASE   When Country is Null Then 1 Else 0 end)) as Country_Null,
(select sum ( CASE   When RegistrationDate is Null Then 1 Else 0 end )) as RegistrationDate_Null
    From Banking.Customers

    select 
(select sum ( CASE When AccountID is Null Then 1 Else 0 end )) as AccountID_Null,
(select sum ( CASE   When CustomerID is Null Then 1 Else 0 end)) as CustomerID_Null,
(select sum ( CASE   When AccountType is Null Then 1 Else 0 end)) as AccountType_Null,
(select sum ( CASE   When OpenDate is Null Then 1 Else 0 end)) as OpenDate_Null,
(select sum ( CASE   When Status is Null Then 1 Else 0 end)) as Status_Null
    From Banking.Accounts

    select 
(select sum ( CASE When TxnID is Null Then 1 Else 0 end )) as TxnID_Null,
(select sum ( CASE   When AccountID is Null Then 1 Else 0 end)) as AccountID_Null,
(select sum ( CASE   When TxnDate is Null Then 1 Else 0 end)) as TxnDate_Null,
(select sum ( CASE   When Amount is Null Then 1 Else 0 end)) as Amount_Null,
(select sum ( CASE   When TxnType is Null Then 1 Else 0 end)) as TxnType_Null,
(select sum ( CASE   When Channel is Null Then 1 Else 0 end)) as Channel_Null,
(select sum ( CASE   When Country is Null Then 1 Else 0 end)) as Country_Null,
(select sum ( CASE   When MerchantCategory is Null Then 1 Else 0 end)) as MerchantCategory_Null
    From Banking.Transactions 
    /* Check for duplicates*/
    Select TxnID , count (*) as Copies From Banking.Transactions group by TxnID Having count (*) >1;
    Select AccountID , count (*) as Copies From Banking.Accounts group by AccountID Having count (*) >1 ;
    Select CustomerID , count (*) as Copies From Banking.Customers group by CustomerID Having count (*) >1 ;
    
    /* Does every account belong to an existing customer, and does every transaction belong to an existing account?*/ 
     Select 
     A.CustomerID
     From Banking.Accounts A
     LEFT JOIN 
     Banking.Customers C on A.CustomerID = C.CustomerID Where C.CustomerID is null

     Select 
      T.AccountID
     From Banking.Transactions T
     LEFT JOIN 
     Banking.Accounts A on T.AccountID = A.AccountID Where A.AccountID is null

     /* Are all amounts positive? What are the minimum, maximum, and average amount per transaction type?*/
     Select * 
     From Banking.Transactions
     Where Amount <0 


     Select TxnType ,
     MIN (Amount) as Min_amount_per,
      MAX (Amount) as Max_amount_per,
      AVG (Amount) as Avreg_amount_per
      from Banking.Transactions
      Group By TxnType 

      /* Are there transactions dated before the account's OpenDate ? How many, and on how many
accounts?*/

Select 
 T.TxnID,
 A.OpenDate,
 T.TxnDate
From Banking.Transactions T
     LEFT JOIN 
     Banking.Accounts A on T.AccountID = A.AccountID Where  T.TxnDate < A.OpenDate
     
/* Does any account have no transactions at all?*/
Select 
   A.AccountID
From Banking.Accounts A
     LEFT JOIN 
     Banking.Transactions T on A.AccountID = T.AccountID Where T.AccountID is Null 

