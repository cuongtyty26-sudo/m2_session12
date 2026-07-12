
-- tạo procedure cập nhật lương
DELIMITER $$
CREATE PROCEDURE IncreaseSalary
(
    IN p_emp_id INT,
    IN p_new_salary DECIMAL(10,2),
    IN p_reason TEXT
)
BEGIN
    DECLARE v_count INT;
    DECLARE v_old_salary DECIMAL(10,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION

    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Transaction thất bại';
    END;

    START TRANSACTION;
    SELECT COUNT(*)
    INTO v_count
    FROM employees
    WHERE employee_id = p_emp_id;
    IF v_count = 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Nhân viên không tồn tại';
    ELSE
        SELECT base_salary
        INTO v_old_salary
        FROM salaries
        WHERE employee_id = p_emp_id;
        UPDATE salaries
        SET base_salary = p_new_salary
        WHERE employee_id = p_emp_id;
        INSERT INTO salary_history
        (
            employee_id,
            old_salary,
            new_salary,
            reason
        )
        VALUES
        (
            p_emp_id,
            v_old_salary,
            p_new_salary,
            p_reason
        );
        COMMIT;
    END IF;
END$$
DELIMITER ;

-- kiểm thử
CALL IncreaseSalary
(
    1,
    15000,
    'Đánh giá cuối năm'
);
SELECT * FROM salaries;

SELECT *
FROM salary_history;

-- procedure xóa bảng salaries và amployess
DELIMITER $$
CREATE PROCEDURE DeleteEmployee
(
    IN p_emp_id INT
)
BEGIN
    DECLARE v_count INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Transaction thất bại';
    END;

    START TRANSACTION;
    SELECT COUNT(*)
    INTO v_count
    FROM employees
    WHERE employee_id=p_emp_id;
    IF v_count=0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT='Nhân viên không tồn tại';
    ELSE
        DELETE
        FROM salaries
        WHERE employee_id=p_emp_id;
        DELETE
        FROM employees
        WHERE employee_id=p_emp_id;
        COMMIT;
    END IF;
END$$
DELIMITER ;

-- kiểm thử

CALL DeleteEmployee(1);

CALL IncreaseSalary
(
    999,
    20000,
    'Test'
);

-- xóa 
DROP PROCEDURE IF EXISTS IncreaseSalary;

DROP PROCEDURE IF EXISTS DeleteEmployee;











