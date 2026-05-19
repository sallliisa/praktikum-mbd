use bankdb;

-- DROP FUNCTION fn_GetCustomerAccountCount;
-- DELIMITER //
-- CREATE FUNCTION fn_GetCustomerAccountCount(p_customer_id CHAR(36))
-- RETURNS DOUBLE
-- DETERMINISTIC
-- BEGIN
-- 	DECLARE account_count DOUBLE;
-- 	SELECT COUNT(account_id) INTO account_count FROM accounts WHERE customer_id = p_customer_id;
--     RETURN account_count;
-- END//
-- DELIMITER ;

-- SELECT fn_GetCustomerAccountCount("14f35ff7-5574-4e12-ad89-7e7704a02e62");

-- DROP FUNCTION fn_GetTotalBalanceByCustomer;
-- DELIMITER //
-- CREATE FUNCTION fn_GetTotalBalanceByCustomer(p_customer_id CHAR(36))
-- RETURNS DOUBLE
-- DETERMINISTIC
-- BEGIN
-- 	DECLARE total_balance DOUBLE;
--     SELECT SUM(balance) INTO total_balance FROM accounts WHERE customer_id = p_customer_id GROUP BY customer_id;
--     RETURN total_balance;
-- END//
-- DELIMITER ;

-- SELECT fn_GetTotalBalanceByCustomer("14f35ff7-5574-4e12-ad89-7e7704a02e62");

DROP FUNCTION IF EXISTS fn_GetActiveLoanCount;
DELIMITER //
CREATE FUNCTION fn_GetActiveLoanCount()
RETURNS INT
DETERMINISTIC
BEGIN
	DECLARE total_active_loan DOUBLE;
    SELECT COUNT(loan_id) INTO total_active_loan FROM loans WHERE status = "active";
    RETURN total_active_loan;
END//
DELIMITER ;

SELECT fn_GetActiveLoanCount();

DROP FUNCTION IF EXISTS fn_GetAccountNetFlow;
DELIMITER //
CREATE FUNCTION fn_GetAccountNetFlow(p_account_id CHAR(36))
RETURNS DOUBLE
DETERMINISTIC
BEGIN
	DECLARE in_flow DOUBLE;
    DECLARE out_flow DOUBLE;
    SELECT COALESCE(SUM(amount), 0) INTO in_flow FROM transactions WHERE 
		transaction_type_id = (SELECT transaction_type_id FROM transaction_types WHERE name = 'Deposit') AND
        account_id = p_account_id;
	SELECT COALESCE(SUM(amount), 0) INTO out_flow FROM transactions WHERE 
		(
			transaction_type_id = (SELECT transaction_type_id FROM transaction_types WHERE name = 'Withdrawal') OR
            transaction_type_id = (SELECT transaction_type_id FROM transaction_types WHERE name = 'Transfer')
		) AND
        account_id = p_account_id;
    RETURN in_flow - out_flow;
END//
DELIMITER ;

SELECT fn_GetAccountNetFlow("1118a259-aa7d-402b-9f1f-72555ed15180");
SELECT * FROM transactions WHERE account_id = '1118a259-aa7d-402b-9f1f-72555ed15180';


DROP FUNCTION IF EXISTS fn_GetCustomerFinancialSummary;
DELIMITER //
CREATE FUNCTION fn_GetCustomerFinancialSummary(p_customer_id CHAR(36))
RETURNS DOUBLE
DETERMINISTIC
BEGIN
	DECLARE total_balance DOUBLE;
    DECLARE total_loan DOUBLE;
    SELECT SUM(balance) INTO total_balance FROM accounts WHERE customer_id = p_customer_id GROUP BY customer_id;
    SELECT SUM(loan_amount) INTO total_loan FROM loans WHERE customer_id = p_customer_id GROUP BY customer_id;
    RETURN total_balance - total_loan;
END//
DELIMITER ;

SELECT fn_GetCustomerFinancialSummary("14f35ff7-5574-4e12-ad89-7e7704a02e62");

-- DROP FUNCTION IF EXISTS fn_GetCustomerTotalLoan;
-- DELIMITER //
-- CREATE FUNCTION fn_GetCustomerTotalLoan(p_customer_id CHAR(36))
-- RETURNS DOUBLE
-- DETERMINISTIC
-- BEGIN
--     DECLARE total_loan DOUBLE;
--     SELECT SUM(loan_amount) INTO total_loan FROM loans WHERE customer_id = p_customer_id GROUP BY customer_id;
--     RETURN total_loan;
-- END//
-- DELIMITER ;

-- SELECT fn_GetCustomerTotalLoan("14f35ff7-5574-4e12-ad89-7e7704a02e62");

-- DROP TRIGGER IF EXISTS tr_CheckInitialBalance_BeforeInsert;
-- DELIMITER //
-- CREATE TRIGGER tr_CheckInitialBalance_BeforeInsert
-- BEFORE INSERT ON accounts
-- FOR EACH ROW
-- BEGIN
-- 	IF NEW.balance < 0 THEN
--         SIGNAL SQLSTATE '45000'
--         SET MESSAGE_TEXT = 'Saldo negatif';
--     END IF;
-- END // 
-- DELIMITER ;

-- INSERT INTO accounts (customer_id, account_number, account_type, balance) VALUES ('13aac759-5c49-42dc-9693-0f46cb1337bb', '1234567890', 'savings', -100);
-- INSERT INTO accounts (customer_id, account_number, account_type, balance) VALUES ('13aac759-5c49-42dc-9693-0f46cb1337bb', '1234567890', 'savings', 100);

-- select * from transactions;
-- select * from accounts;
-- select * from loans;

-- DROP TRIGGER IF EXISTS tr_CheckBalance_BeforeTransaction;
-- DELIMITER //
-- CREATE TRIGGER tr_CheckBalance_BeforeTransaction
-- BEFORE INSERT ON transactions
-- FOR EACH ROW
-- BEGIN
-- 	DECLARE account_balance DOUBLE;
--     SELECT balance INTO account_balance FROM accounts WHERE account_id = NEW.account_id;
-- 	IF account_balance < NEW.amount THEN
--         SIGNAL SQLSTATE '45000'
--         SET MESSAGE_TEXT = 'Saldo tidak mencukupi';
--     END IF;
-- END // 
-- DELIMITER ;

-- INSERT INTO transactions (account_id, transaction_type_id, amount, description, reference_account) VALUES ('0462087e-4adf-11f1-b04c-feefb4b56f0e', 2, 500, 'asd', '1234567890');

-- DROP TRIGGER IF EXISTS tr_CheckMinimumLoanAmount_BeforeInsert;
-- DELIMITER //
-- CREATE TRIGGER tr_CheckMinimumLoanAmount_BeforeInsert
-- BEFORE INSERT ON loans
-- FOR EACH ROW
-- BEGIN
-- 	IF NEW.loan_amount < 100 THEN
--         SIGNAL SQLSTATE '45000'
--         SET MESSAGE_TEXT = 'Total pinjaman kurang';
--     END IF;
-- END // 
-- DELIMITER ;

-- INSERT INTO loans (customer_id, loan_amount, interest_rate, loan_terms_months, start_date, end_date) VALUES ('287bf982-89ce-44b5-bfdd-49407600309a', 50, 12.5, 5, '2025-04-27', '2024-05-19');

DROP TRIGGER IF EXISTS tr_LimitAccountsPerCustomer;
DELIMITER //
CREATE TRIGGER tr_LimitAccountsPerCustomer
BEFORE INSERT ON accounts
FOR EACH ROW
BEGIN
	DECLARE total_accounts DOUBLE;
    SELECT COUNT(account_id) INTO total_accounts FROM accounts WHERE customer_id = NEW.customer_id;
	IF total_accounts >= 3 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Maximum accounts reached';
    END IF;
END // 
DELIMITER ;

INSERT INTO accounts (customer_id, account_number, account_type, balance)
	VALUES ('287bf982-89ce-44b5-bfdd-49407600309a', 1234567890, 'savings', 12.2);
SELECT * FROM accounts WHERE customer_id = '287bf982-89ce-44b5-bfdd-49407600309a';

DROP TRIGGER IF EXISTS tr_BlockInvalidReferenceAccount;
DELIMITER //
CREATE TRIGGER tr_BlockInvalidReferenceAccount
BEFORE INSERT ON transactions
FOR EACH ROW
BEGIN
	DECLARE target_account_count INTEGER;
    SELECT COUNT(account_id) INTO target_account_count FROM accounts WHERE account_number = NEW.reference_account;
	IF target_account_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid reference account';
    END IF;
END // 
DELIMITER ; 

INSERT INTO transactions (account_id, transaction_type_id, amount, description, reference_account)
	VALUES ('1118a259-aa7d-402b-9f1f-72555ed15180', 3, 0.1, 'asd', '1111111190');
SELECT * FROM accounts WHERE account_number = '1111111190';

DROP TRIGGER IF EXISTS tr_EnsureMinimumBalance;
DELIMITER //
CREATE TRIGGER tr_EnsureMinimumBalance
BEFORE INSERT ON transactions
FOR EACH ROW
BEGIN
	IF (
		(
			(NEW.transaction_type_id = (SELECT transaction_type_id FROM transaction_types WHERE name = 'Withdrawal')) 
				OR 
			(NEW.transaction_type_id = (SELECT transaction_type_id FROM transaction_types WHERE name = 'Transfer'))
        )
			AND
		(
			(SELECT balance FROM accounts WHERE account_id = NEW.account_id) - NEW.amount < 1000
        )
	) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Not enough minimum balance';
    END IF;
END // 
DELIMITER ; 

INSERT INTO transactions (account_id, transaction_type_id, amount, description, reference_account)
	VALUES ('1118a259-aa7d-402b-9f1f-72555ed15180', 3, 1400, 'asd', '4643651470');
SELECT * FROM accounts WHERE account_id = '1118a259-aa7d-402b-9f1f-72555ed15180';