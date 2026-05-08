USE bankdb;

DELIMITER //
CREATE PROCEDURE sp_CreateCustomer (
	IN p_first_name VARCHAR(50),
    IN p_last_name VARCHAR(50),
    IN p_email VARCHAR(50),
    IN p_phone_number VARCHAR(50),
    IN p_address VARCHAR(255)
)
BEGIN
	INSERT INTO customers
		(first_name, last_name, email, phone_number, address)
		VALUES (p_first_name, p_last_name, p_email, p_phone_number, p_address);
END//

-- Create customer
CALL sp_CreateCustomer("Budi", "Anderson", "budianderson@gmail.com", "085112345555", "Jl. Mawar 124 Blok C");
SELECT * FROM customers WHERE first_name = "Budi";

DELIMITER //
CREATE PROCEDURE sp_CreateAccount (
	IN p_customer_id CHAR(36),
    IN p_account_number CHAR(10),
    IN p_account_type VARCHAR(50),
    IN p_balance DECIMAL(18,2)
)
BEGIN
	IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = "Customer ID tidak ditemukan";
	END IF;
	INSERT INTO accounts
		(customer_id, account_number, account_type, balance)
		VALUES (p_customer_id, p_account_number, p_account_type, p_balance);
END//

-- Customer ID invalid (expected error)
CALL sp_CreateAccount("123456789012345678901234567890123456", "1234567890", "savings", 0.0);
-- Customer ID invalid
CALL sp_CreateAccount("13aac759-5c49-42dc-9693-0f46cb1337bb", "1234567890", "savings", 0.0);
SELECT * FROM accounts WHERE account_number = "1234567890";

DELIMITER //
CREATE PROCEDURE sp_MakeTransaction (
	IN p_account_id CHAR(36),
    IN p_transaction_type_id INT,
    IN p_amount DECIMAL(18,2),
    IN p_description VARCHAR(50),
    IN p_reference_account CHAR(36)
)
BEGIN
	IF NOT EXISTS (SELECT 1 FROM accounts WHERE account_id = p_account_id) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = "Akun sumber tidak ditemukan";
	END IF;
    IF NOT EXISTS (SELECT 1 FROM accounts WHERE account_number = p_reference_account) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = "Rekening tujuan tidak ditemukan";
	END IF;
    IF ((p_amount) > (SELECT balance FROM accounts WHERE account_id = p_account_id)) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = "Saldo rekening tidak mencukupi";
	END IF;
    IF p_amount <= 0 THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = "Nominal transaksi tidak valid";
	END IF;
    UPDATE accounts
		SET balance = balance - p_amount
        WHERE account_id = p_account_id;
	UPDATE accounts
		SET balance = balance + p_amount
        WHERE account_number = p_reference_account;
	INSERT INTO transactions
		(account_id, transaction_type_id, amount, description, reference_account)
		VALUES (p_account_id, p_transaction_type_id, p_amount, p_description, p_reference_account);
END//

DELIMITER //
CREATE PROCEDURE sp_GetCustomerSummary (
	IN p_customer_id CHAR(36)
)
BEGIN
	IF NOT EXISTS (SELECT 1 FROM customers WHERE customer_id = p_customer_id) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = "Nasabah tidak ditemukan";
	END IF;
	SELECT
        CONCAT(c.first_name, ' ', c.last_name) AS nama_lengkap,
        (
            SELECT COUNT(*)
				FROM accounts a
				WHERE a.customer_id = c.customer_id
        ) AS jumlah_rekening,
        (
            SELECT COALESCE(SUM(a.balance), 0)
				FROM accounts a
				WHERE a.customer_id = c.customer_id
        ) AS jumlah_total_saldo,
        (
            SELECT COUNT(*)
				FROM loans l
				WHERE l.customer_id = c.customer_id AND l.status = 'active'
        ) AS jumlah_pinjaman_aktif,
        (
            SELECT COALESCE(SUM(l.loan_amount), 0)
				FROM loans l
				WHERE l.customer_id = c.customer_id AND l.status = 'active'
        ) AS jumlah_total_pinjaman
	FROM customers c
    WHERE c.customer_id = p_customer_id;
END//

DELIMITER ;

-- Create customer
CALL sp_CreateCustomer("Budi", "Anderson", "budianderson@gmail.com", "085112345555", "Jl. Mawar 124 Blok C");

-- Customer ID invalid (expected error)
CALL sp_CreateAccount("123456789012345678901234567890123456", "1234567890", "savings", 0.0);
-- Customer ID invalid
CALL sp_CreateAccount("13aac759-5c49-42dc-9693-0f46cb1337bb", "1234567890", "savings", 0.0);

-- Corette Vicent sebelum transfer
CALL sp_GetCustomerSummary("14f35ff7-5574-4e12-ad89-7e7704a02e62");
-- Nester Niccolls sebelum transfer
CALL sp_GetCustomerSummary("23fd617f-9912-4a67-b5cb-60147b25930c");
-- Transfer 50 dari Corette Vicent ke Nester Niccolls
CALL sp_MakeTransaction("1118a259-aa7d-402b-9f1f-72555ed15180", 1, 50, "Transaksi Deposit", 6037525484);
-- Corette Vicent setelah transfer
CALL sp_GetCustomerSummary("14f35ff7-5574-4e12-ad89-7e7704a02e62");
-- Nester Niccolls setelah transfer
CALL sp_GetCustomerSummary("23fd617f-9912-4a67-b5cb-60147b25930c");