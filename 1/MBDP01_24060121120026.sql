USE bankdb;

CREATE VIEW v_customer_all AS
	SELECT * FROM customers;

CREATE VIEW v_deposit_transaction AS
	SELECT * FROM transactions
	WHERE transaction_type_id = (SELECT transaction_type_id FROM transaction_types WHERE name = 'Deposit');
    
CREATE VIEW v_transfer_transaction AS
	SELECT * FROM transactions
	WHERE transaction_type_id = (SELECT transaction_type_id FROM transaction_types WHERE name = 'Transfer');
    
SELECT * FROM v_customer_all;
SELECT * FROM v_deposit_transaction;
SELECT * FROM v_transfer_transaction;