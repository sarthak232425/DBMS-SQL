/********************************************************************
 1. View All Customers
********************************************************************/
SELECT * 
FROM CUSTOMER;

/********************************************************************
 2. Find All Active Accounts and Their Balances
********************************************************************/
SELECT 
    a.account_id,
    a.account_number,
    a.account_type,
    a.balance,
    c.name AS customer_name
FROM ACCOUNT_TABLE a
JOIN CUSTOMER c ON a.customer_id = c.customer_id
WHERE a.status = 'Active';

/********************************************************************
 3. Show All Transactions for a Specific Account
********************************************************************/
SELECT 
    txn_id,
    txn_type,
    amount,
    txn_time,
    channel
FROM TRANSACTION_LOG
WHERE account_id = 1
ORDER BY txn_time DESC;

/********************************************************************
 4. Top 3 Customers by Account Balance
********************************************************************/
SELECT 
    c.name,
    SUM(a.balance) AS total_balance
FROM CUSTOMER c
JOIN ACCOUNT_TABLE a ON c.customer_id = a.customer_id
GROUP BY c.name
ORDER BY total_balance DESC
LIMIT 3;

/********************************************************************
 5. Customers With Loans and Their Outstanding Amount
********************************************************************/
SELECT 
    c.name,
    l.loan_type,
    l.principal_amount,
    l.outstanding_amount,
    l.status
FROM LOAN l
JOIN CUSTOMER c ON l.customer_id = c.customer_id
ORDER BY outstanding_amount DESC;

/********************************************************************
 6. Detect Accounts With Fraud Alerts
********************************************************************/
SELECT 
    fa.alert_id,
    c.name AS customer_name,
    fa.alert_type,
    fa.alert_details,
    fa.alert_time,
    fa.resolved
FROM FRAUD_ALERT fa
JOIN ACCOUNT_TABLE a ON fa.account_id = a.account_id
JOIN CUSTOMER c ON a.customer_id = c.customer_id
ORDER BY fa.alert_time DESC;

/********************************************************************
 7. Financial Overview Using the View
********************************************************************/
SELECT * 
FROM vw_customer_assets;

/********************************************************************
 8. Trigger Test — Insert a Transaction and See the Auto Balance Update
********************************************************************/
INSERT INTO TRANSACTION_LOG (account_id, txn_type, amount, channel) 
VALUES (1, 'Credit', 10000, 'UPI');

SELECT account_id, balance 
FROM ACCOUNT_TABLE
WHERE account_id = 1;

/********************************************************************
 9. Trigger Test — Fraud Alert Creation
********************************************************************/
INSERT INTO TRANSACTION_LOG (account_id, txn_type, amount) VALUES
(1, 'Debit', 100),
(1, 'Debit', 100),
(1, 'Debit', 100),
(1, 'Debit', 100),
(1, 'Debit', 100),
(1, 'Debit', 100);

SELECT * 
FROM FRAUD_ALERT
WHERE account_id = 1;

/********************************************************************
 10. Accounts With Negative Balances
********************************************************************/
SELECT 
    a.account_number,
    c.name,
    a.balance
FROM ACCOUNT_TABLE a
JOIN CUSTOMER c ON a.customer_id = c.customer_id
WHERE a.balance < 0;