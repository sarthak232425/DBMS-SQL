-- Core banking database storing financial relationships and transaction history
CREATE DATABASE banking_management;
USE banking_management;

/********************************************************************
 CUSTOMER: The foundation of banking relationships
 Purpose: Stores legally verified identities for regulatory compliance
 Critical for: KYC norms, transaction authentication, service personalization
********************************************************************/
CREATE TABLE CUSTOMER (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,  -- Master identifier for all financial relationships
    name VARCHAR(150) NOT NULL,                 -- Legal name for contractual agreements
    email VARCHAR(150) UNIQUE,                  -- Primary communication channel
    phone VARCHAR(20),                          -- Regulatory requirement for fraud alerts
    dob DATE,                                   -- Age verification for product eligibility
    address TEXT,                               -- Legal jurisdiction determination
    kyc_status ENUM('Pending', 'Verified', 'Rejected') DEFAULT 'Pending',  -- Compliance gateway
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP  -- Customer lifecycle tracking
);

/********************************************************************
 ACCOUNT_TABLE: Financial asset repository
 Purpose: Holds monetary value and transaction capabilities
 Critical for: Liquidity management, interest calculation, wealth tracking
********************************************************************/
CREATE TABLE ACCOUNT_TABLE (
    account_id BIGINT PRIMARY KEY AUTO_INCREMENT,  -- Unique financial asset identifier
    customer_id INT NOT NULL,                     -- Ownership linkage to CUSTOMER
    account_number VARCHAR(32) NOT NULL UNIQUE,   -- Public-facing transaction identifier
    account_type ENUM('Savings','Current','Salary') DEFAULT 'Savings',  -- Regulatory classification
    balance DECIMAL(18,2) DEFAULT 0.00,           -- Real-time financial position
    status ENUM('Active','Frozen','Closed') DEFAULT 'Active',  -- Operational control state
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,  -- Financial relationship inception
    
    -- Enforces customer accountability for financial assets
    FOREIGN KEY (customer_id) REFERENCES CUSTOMER(customer_id)
);

/********************************************************************
 TRANSACTION_LOG: Financial event registry
 Purpose: Records value exchange with immutable audit trail
 Critical for: Dispute resolution, financial reconciliation, behavior analysis
********************************************************************/
CREATE TABLE TRANSACTION_LOG (
    txn_id BIGINT PRIMARY KEY AUTO_INCREMENT,    -- Irreversible financial event record
    account_id BIGINT NOT NULL,                  -- Asset movement point
    txn_type ENUM('Credit','Debit') NOT NULL,    -- Value flow direction
    amount DECIMAL(18,2) NOT NULL,               -- Monetary value exchanged
    txn_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,  -- Legal event timestamp
    channel ENUM('ATM','Branch','Internet','Mobile','POS','NEFT','IMPS','RTGS','UPI') DEFAULT 'Mobile',  -- Service delivery point
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,  -- System record timestamp
    
    -- Maintains financial asset integrity through transactions
    FOREIGN KEY (account_id) REFERENCES ACCOUNT_TABLE(account_id)
);

/********************************************************************
 LOAN: Credit risk management system
 Purpose: Tracks capital deployment and repayment obligations
 Critical for: Interest income generation, credit risk assessment, portfolio management
********************************************************************/
CREATE TABLE LOAN (
    loan_id BIGINT PRIMARY KEY AUTO_INCREMENT,   -- Credit facility identifier
    customer_id INT NOT NULL,                    -- Debt obligation linkage
    loan_type VARCHAR(80),                       -- Regulatory capital classification
    principal_amount DECIMAL(18,2),              -- Original capital deployed
    outstanding_amount DECIMAL(18,2),            -- Active credit exposure
    issue_date DATE,                             -- Capital deployment date
    maturity_date DATE,                          -- Contractual obligation endpoint
    status ENUM('Active','Closed','Defaulted') DEFAULT 'Active',  -- Credit health indicator
    
    -- Ensures customer liability tracking
    FOREIGN KEY (customer_id) REFERENCES CUSTOMER(customer_id)
);

/********************************************************************
 FRAUD_ALERT: Financial security mechanism
 Purpose: Detects and contains suspicious financial activities
 Critical for: Asset protection, regulatory compliance, trust preservation
********************************************************************/
CREATE TABLE FRAUD_ALERT (
    alert_id BIGINT PRIMARY KEY AUTO_INCREMENT,  -- Security incident reference
    account_id BIGINT NOT NULL,                  -- Compromised financial asset
    alert_type VARCHAR(100) NOT NULL,            -- Threat classification
    alert_details TEXT,                          -- Forensic evidence repository
    alert_time DATETIME DEFAULT CURRENT_TIMESTAMP,  -- Incident detection timestamp
    resolved BOOLEAN DEFAULT FALSE,              -- Containment status indicator
    
    -- Links security events to financial assets
    FOREIGN KEY (account_id) REFERENCES ACCOUNT_TABLE(account_id)
);

/********************************************************************
 SECURITY PROTOCOL: Account creation safeguard
 Purpose: Prevents unauthorized financial asset establishment
 Critical for: Regulatory compliance, identity theft prevention
********************************************************************/
DELIMITER $$
CREATE TRIGGER trg_account_before_insert
BEFORE INSERT ON ACCOUNT_TABLE
FOR EACH ROW
BEGIN
    DECLARE customer_kyc VARCHAR(30);
    
    -- Verify legal identity status
    SELECT kyc_status INTO customer_kyc 
    FROM CUSTOMER WHERE customer_id = NEW.customer_id;
    
    -- Enforce financial access control
    IF customer_kyc != 'Verified' THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Financial account creation requires identity verification';
    END IF;
END$$
DELIMITER ;

/********************************************************************
 FINANCIAL INTEGRITY SYSTEM: Real-time balance maintenance
 Purpose: Ensures accurate financial position reporting
 Critical for: Trust preservation, regulatory reporting
********************************************************************/
DELIMITER $$
CREATE TRIGGER trg_txn_after_insert
AFTER INSERT ON TRANSACTION_LOG
FOR EACH ROW
BEGIN
    -- Update financial position
    IF NEW.txn_type = 'Debit' THEN
        UPDATE ACCOUNT_TABLE 
        SET balance = balance - NEW.amount 
        WHERE account_id = NEW.account_id;
    ELSE
        UPDATE ACCOUNT_TABLE 
        SET balance = balance + NEW.amount 
        WHERE account_id = NEW.account_id;
    END IF;
    
    -- Basic transaction pattern monitoring
    INSERT INTO FRAUD_ALERT (account_id, alert_type, alert_details)
    SELECT NEW.account_id, 'High-Frequency Activity', CONCAT(COUNT(*), ' transactions in 1 hour')
    FROM TRANSACTION_LOG
    WHERE account_id = NEW.account_id
      AND txn_time > NOW() - INTERVAL 1 HOUR
    HAVING COUNT(*) > 5;  -- Simple threshold for demonstration
END$$
DELIMITER ;

/********************************************************************
 OPERATIONAL DATA: Sample financial ecosystem
 Purpose: Demonstrates system capabilities with realistic scenarios
 Critical for: System validation, training, development testing
********************************************************************/
INSERT INTO CUSTOMER (name, email, phone, dob, address, kyc_status) VALUES
('Aarav Sharma', 'aarav@bank.com', '9191919191', '1990-01-15', 'Mumbai', 'Verified'),
('Nandini Patel', 'nandini@bank.com', '9292929292', '1985-11-22', 'Delhi', 'Verified');

INSERT INTO ACCOUNT_TABLE (customer_id, account_number, balance) VALUES
(1, 'INN00100010001', 250000),
(2, 'INN00100010002', 175000);

INSERT INTO TRANSACTION_LOG (account_id, txn_type, amount) VALUES
(1, 'Credit', 50000),
(1, 'Debit', 20000),
(2, 'Debit', 50000);

INSERT INTO LOAN (customer_id, loan_type, principal_amount, outstanding_amount) VALUES
(1, 'Home Loan', 7500000, 6500000);

/********************************************************************
 FINANCIAL OVERVIEW: Customer asset summary
 Purpose: Provides consolidated financial position
 Critical for: Relationship management, service personalization
********************************************************************/
CREATE VIEW vw_customer_assets AS
SELECT 
    c.customer_id,
    c.name,
    SUM(a.balance) AS total_deposits,
    SUM(l.outstanding_amount) AS total_credit
FROM CUSTOMER c
LEFT JOIN ACCOUNT_TABLE a ON c.customer_id = a.customer_id
LEFT JOIN LOAN l ON c.customer_id = l.customer_id
GROUP BY c.customer_id, c.name;