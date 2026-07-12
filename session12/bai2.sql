-- session12_bai2  --
-- procuduce ktra hàng tồn
DELIMITER $$
CREATE PROCEDURE sp_create_order
(
    IN p_customer_id INT,
    IN p_product_id INT,
    IN p_quantity INT,
    IN p_price DECIMAL(10,2)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_order_id INT;

    START TRANSACTION;
    SELECT stock_quantity
    INTO v_stock
    FROM inventory
    WHERE product_id = p_product_id;
    IF v_stock IS NULL THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Sản phẩm không tồn tại';
    ELSEIF v_stock < p_quantity THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Số lượng tồn kho không đủ';
    ELSE
        INSERT INTO orders
        (
            customer_id,
            total_amount,
            status
        )
        VALUES
        (
            p_customer_id,
            p_quantity*p_price,
            'Pending'
        );
        SET v_order_id = LAST_INSERT_ID();
        INSERT INTO order_items
        (
            order_id,
            product_id,
            quantity,
            price
        )
        VALUES
        (
            v_order_id,
            p_product_id,
            p_quantity,
            p_price
        );
        UPDATE inventory
        SET stock_quantity = stock_quantity - p_quantity
        WHERE product_id = p_product_id;
        COMMIT;
    END IF;
END$$
DELIMITER ;


-- procedure ktra trạng thái đơn hàng
DELIMITER $$
CREATE PROCEDURE sp_pay_order
(
    IN p_order_id INT,
    IN p_payment_method ENUM('Credit Card','PayPal','Bank Transfer','Cash')
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_total DECIMAL(10,2);

    START TRANSACTION;
    SELECT status,total_amount
    INTO v_status,v_total
    FROM orders
    WHERE order_id=p_order_id;
    IF v_status<>'Pending' THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Đơn hàng không ở trạng thái Pending';
    ELSE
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
            v_total,
            p_payment_method,
            'Completed'
        );
        UPDATE orders
        SET status='Completed'
        WHERE order_id=p_order_id;
        COMMIT;
    END IF;
END$$
DELIMITER ;


-- procudure ktra nếu đơn hàng pending trả về kho xóa order

DELIMITER $$
CREATE PROCEDURE sp_cancel_order
(
    IN p_order_id INT
)
BEGIN
    DECLARE v_status VARCHAR(20);

    START TRANSACTION;
    SELECT status
    INTO v_status
    FROM orders
    WHERE order_id=p_order_id;
    IF v_status<>'Pending' THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Chỉ được hủy đơn Pending';
    ELSE
        UPDATE inventory i
        JOIN order_items oi
        ON i.product_id=oi.product_id
        SET i.stock_quantity=i.stock_quantity+oi.quantity
        WHERE oi.order_id=p_order_id;
        DELETE FROM order_items
        WHERE order_id=p_order_id;
        UPDATE orders
        SET status='Cancelled'
        WHERE order_id=p_order_id;
        COMMIT;
    END IF;
END$$
DELIMITER ;


-- xóa procedure
DROP PROCEDURE IF EXISTS sp_create_order;

DROP PROCEDURE IF EXISTS sp_pay_order;

DROP PROCEDURE IF EXISTS sp_cancel_order;