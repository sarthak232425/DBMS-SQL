-- =============================================
-- LOAN RISK ASSESSMENT SYSTEM
-- Complete SQL Implementation
-- =============================================

-- ***************
-- DATABASE SETUP
-- ***************
DROP DATABASE IF EXISTS loan_risk_system;
CREATE DATABASE loan_risk_system;
USE loan_risk_system;

-- ***************
-- TABLE DEFINITIONS
-- ***************
CREATE TABLE applicants (
  applicant_id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(100) UNIQUE NOT NULL,
  credit_score INT NOT NULL CHECK (credit_score BETWEEN 300 AND 850),
  monthly_income DECIMAL(10,2) NOT NULL CHECK (monthly_income >= 0),
  employment_status ENUM('Employed','Self-Employed','Unemployed') NOT NULL,
  debt_to_income_ratio DECIMAL(5,2) NOT NULL CHECK (debt_to_income_ratio BETWEEN 0 AND 1),
  last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) COMMENT 'Stores applicant financial profiles';

CREATE TABLE loans (
  loan_id INT PRIMARY KEY AUTO_INCREMENT,
  applicant_id INT NOT NULL,
  amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
  term_months INT NOT NULL CHECK (term_months BETWEEN 6 AND 360),
  interest_rate DECIMAL(5,2) NOT NULL CHECK (interest_rate BETWEEN 0 AND 25),
  purpose ENUM('Mortgage','Auto','Education','Personal','Business') NOT NULL,
  status ENUM('Pending','Approved','Rejected','Under Review') DEFAULT 'Pending',
  application_date DATE NOT NULL,
  decision_date DATE,
  FOREIGN KEY (applicant_id) REFERENCES applicants(applicant_id) ON DELETE CASCADE
) COMMENT 'Loan applications with decision tracking';

-- ***************
-- SAMPLE DATA
-- ***************
-- Applicants from Maharashtra
INSERT INTO applicants VALUES
(1, 'Ganesh Patil', 'ganesh.patil@example.com', 725, 65000.00, 'Employed', 0.32, NOW()),
(2, 'Aarti Deshmukh', 'aarti.deshmukh@example.com', 680, 42000.00, 'Self-Employed', 0.41, NOW()),
(3, 'Vikram Jadhav', 'vikram.jadhav@example.com', 590, 38000.00, 'Employed', 0.63, NOW());

-- Loans linked to the above applicants
INSERT INTO loans VALUES
(101, 1, 250000.00, 60, 7.50, 'Auto', 'Pending', CURDATE(), NULL),
(102, 2, 1500000.00, 240, 4.25, 'Mortgage', 'Pending', CURDATE(), NULL),
(103, 3, 100000.00, 36, 12.99, 'Personal', 'Pending', CURDATE(), NULL);


-- ***************
-- RISK CALCULATION VIEW
-- ***************
CREATE VIEW applicant_risk AS
SELECT 
  a.*,
  /* Comprehensive Risk Score (0-5 scale):
     - 40% Credit Score (300-850 → 0-3.4)
     - 30% Employment Stability
     - 20% Debt Burden
     - 10% Income Level */
  (a.credit_score / 250) + 
  CASE a.employment_status
    WHEN 'Employed' THEN 0.9 
    WHEN 'Self-Employed' THEN 0.6
    ELSE 0.3 
  END +
  (1.0 - LEAST(a.debt_to_income_ratio * 2, 1.0)) +
  LEAST(a.monthly_income / 10000, 0.5) AS risk_score,
  
  CASE 
    WHEN (a.credit_score / 250)  >= 3.5 THEN 'A: Excellent'
    WHEN (a.credit_score / 250)  >= 2.8 THEN 'B: Good'
    WHEN (a.credit_score / 250)  >= 2.0 THEN 'C: Fair'
    ELSE 'D: High Risk'
  END AS risk_grade
FROM applicants a;

-- ***************
-- APPROVAL PROCEDURE
-- ***************
DELIMITER //
CREATE PROCEDURE process_loan_decisions()
BEGIN
  -- Update loan statuses based on risk
  UPDATE loans l
  JOIN applicant_risk ar ON l.applicant_id = ar.applicant_id
  SET l.status = CASE
    WHEN ar.risk_grade IN ('A: Excellent','B: Good') 
     AND ar.debt_to_income_ratio < 0.45 THEN 'Approved'
    WHEN ar.risk_grade = 'D: High Risk' 
     OR ar.debt_to_income_ratio > 0.65 THEN 'Rejected'
    ELSE 'Under Review'
  END,
  l.decision_date = CASE
    WHEN l.status IN ('Approved','Rejected') THEN CURDATE()
    ELSE NULL
  END;
  
  -- Generate audit log
  INSERT INTO decision_audit_log (loan_id, applicant_id, decision, risk_score, risk_grade, decision_time)
  SELECT 
    l.loan_id, 
    l.applicant_id,  -- fully qualified
    l.status, 
    ar.risk_score, 
    ar.risk_grade, 
    NOW()
  FROM loans l
  JOIN applicant_risk ar ON l.applicant_id = ar.applicant_id
  WHERE l.decision_date = CURDATE();
END //
DELIMITER ;


-- ***************
-- AUDIT LOG TABLE
-- ***************
CREATE TABLE decision_audit_log (
  log_id INT PRIMARY KEY AUTO_INCREMENT,
  loan_id INT NOT NULL,
  applicant_id INT NOT NULL,
  decision VARCHAR(20) NOT NULL,
  risk_score DECIMAL(5,2) NOT NULL,
  risk_grade VARCHAR(20) NOT NULL,
  decision_time TIMESTAMP NOT NULL,
  FOREIGN KEY (loan_id) REFERENCES loans(loan_id)
) COMMENT 'Tracks all automated decisions for compliance';

-- ***************
-- OPTIMIZATION
-- ***************
CREATE INDEX idx_risk_factors ON applicants(credit_score, employment_status, debt_to_income_ratio);
CREATE INDEX idx_loan_status ON loans(status, decision_date);

-- ***************
-- TEST EXECUTION
-- ***************
SET SQL_SAFE_UPDATES = 0;
CALL process_loan_decisions();
SET SQL_SAFE_UPDATES = 1;

SELECT * FROM loans WHERE decision_date IS NOT NULL;
select * from decision_audit_log;
select * from applicant_risk;