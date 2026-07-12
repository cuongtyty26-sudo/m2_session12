CREATE TABLE order_logs
(
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    old_status ENUM('Pending','Completed','Cancelled'),
    new_status ENUM('Pending','Completed','Cancelled'),
    log_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY(order_id)
    REFERENCES orders(order_id)
    ON DELETE CASCADE
);


-- Trigger before insert

DELIMITER $$
CREATE TRIGGER before_insert_check_payment
BEFORE INSERT
ON payments
FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(10,2);
    SELECT total_amount
    INTO v_total
    FROM orders
    WHERE order_id=NEW.order_id;
    IF v_total IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Đơn hàng không tồn tại';
    END IF;
    IF NEW.amount<>v_total THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Số tiền thanh toán không khớp với tổng tiền đơn hàng';
    END IF;
END$$
DELIMITER ;


-- trigger after update
DELIMITER $$
CREATE TRIGGER after_update_order_status
AFTER UPDATE
ON orders
FOR EACH ROW
BEGIN
    IF OLD.status<>NEW.status THEN
        INSERT INTO order_logs
        (
            order_id,
            old_status,
            new_status
        )
        VALUES
        (
            NEW.order_id,
            OLD.status,
            NEW.status
        );
    END IF;
END$$
DELIMITER ;

-- tạo procedure
DELIMITER $$
CREATE PROCEDURE sp_update_order_status_with_payment
(
    IN p_order_id INT,
    IN p_new_status ENUM('Pending','Completed','Cancelled'),
    IN p_payment_amount DECIMAL(10,2),
    IN p_payment_method ENUM
    (
        'Credit Card',
        'PayPal',
        'Bank Transfer',
        'Cash'
    )
)

BEGIN
    DECLARE v_old_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION

    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Transaction thất bại. Đã Rollback';
    END;
    START TRANSACTION;
    SELECT status
    INTO v_old_status
    FROM orders
    WHERE order_id=p_order_id;
    IF v_old_status IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Không tìm thấy đơn hàng';
    END IF;

    IF v_old_status=p_new_status THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Trạng thái đơn hàng không thay đổi';
    END IF;

    IF p_new_status='Completed' THEN
        INSERT INTO payments
        (
            order_id,
            amount,
            payment_method,
            status
        )
        VALUES
        (
            p_order_id,
            p_payment_amount,
            p_payment_method,
            'Completed'
        );
    END IF;
    UPDATE orders
    SET status=p_new_status
    WHERE order_id=p_order_id;
    COMMIT;
END$$
DELIMITER ;

-- insert data

INSERT INTO customers
(name,email)
VALUES
('Nguyen Van A','a@gmail.com');

INSERT INTO products
(name,price)
VALUES
('Laptop Dell',20000000);

INSERT INTO inventory
VALUES
(
1,
10,
CURRENT_TIMESTAMP
);

INSERT INTO orders
(
customer_id,
total_amount,
status
)

VALUES
(
1,
40000000,
'Pending'
);


-- call oke
CALL sp_update_order_status_with_payment
(
1,
'Completed',
40000000,
'Cash'
);

-- call failse
CALL sp_update_order_status_with_payment
(
1,
'Completed',
100000,
'Cash'
);


-- xóa trigger và procedure
DROP TRIGGER IF EXISTS before_insert_check_payment;

DROP TRIGGER IF EXISTS after_update_order_status;

DROP PROCEDURE IF EXISTS sp_update_order_status_with_payment;

