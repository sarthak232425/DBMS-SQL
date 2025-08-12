-- =============================================
-- LOAN RISK ASSESSMENT SYSTEM - Example Queries
-- =============================================

-- 1. List all applicants with their loans and current decision status
SELECT 
    a.applicant_id,
    a.name,
    a.credit_score,
    l.loan_id,
    l.amount,
    l.purpose,
    l.status
FROM applicants a
LEFT JOIN loans l ON a.applicant_id = l.applicant_id
ORDER BY a.applicant_id;

-- 2. Find the top 2 highest loan amounts approved
SELECT 
    loan_id,
    applicant_id,
    amount,
    purpose,
    status
FROM loans
WHERE status = 'Approved'
ORDER BY amount DESC
LIMIT 2;

-- 3. Count loans by risk grade
SELECT 
    risk_grade,
    COUNT(*) AS total_loans
FROM applicant_risk ar
JOIN loans l ON ar.applicant_id = l.applicant_id
GROUP BY risk_grade
ORDER BY total_loans DESC;

-- 4. Show applicants with Debt-to-Income ratio over 0.50 (high risk)
SELECT 
    applicant_id,
    name,
    debt_to_income_ratio,
    credit_score
FROM applicants
WHERE debt_to_income_ratio > 0.50
ORDER BY debt_to_income_ratio DESC;

-- 5. Update an applicant’s income and recalculate decision
UPDATE applicants
SET monthly_income = monthly_income + 5000
WHERE applicant_id = 3;

CALL process_loan_decisions();

-- 6. Loans pending review for more than 7 days
SELECT 
    loan_id,
    applicant_id,
    status,
    application_date
FROM loans
WHERE status = 'Under Review'
  AND application_date <= CURDATE() - INTERVAL 7 DAY;

-- 7. Audit log for the last 24 hours
SELECT *
FROM decision_audit_log
WHERE decision_time >= NOW() - INTERVAL 1 DAY
ORDER BY decision_time DESC;

-- 8. Average risk score by employment status
SELECT 
    a.employment_status,
    ROUND(AVG(ar.risk_score), 2) AS avg_risk_score
FROM applicant_risk ar
JOIN applicants a ON ar.applicant_id = a.applicant_id
GROUP BY a.employment_status
ORDER BY avg_risk_score DESC;

-- 9. Insert a new applicant and loan request, then process decision
INSERT INTO applicants (name, email, credit_score, monthly_income, employment_status, debt_to_income_ratio)
VALUES ('Suresh Naik', 'suresh.naik@example.com', 710, 55000, 'Employed', 0.40);

INSERT INTO loans (applicant_id, amount, term_months, interest_rate, purpose, application_date)
VALUES (LAST_INSERT_ID(), 300000, 48, 6.5, 'Business', CURDATE());

CALL process_loan_decisions();

-- 10. Loans approved with interest rate under 8%
SELECT 
    loan_id,
    applicant_id,
    amount,
    interest_rate,
    purpose
FROM loans
WHERE status = 'Approved' AND interest_rate < 8
ORDER BY interest_rate ASC;