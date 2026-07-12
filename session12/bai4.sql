CREATE DATABASE employee_management;
USE employee_management;


-- 1. Bảng departments (Phòng ban)
CREATE TABLE departments (
    department_id INT PRIMARY KEY AUTO_INCREMENT,
    department_name VARCHAR(255) NOT NULL
);

-- 2. Bảng employees (Nhân viên)
CREATE TABLE employees (
    employee_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    hire_date DATE NOT NULL,
    department_id INT NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE CASCADE
);

-- 3. Bảng attendance (Chấm công)
CREATE TABLE attendance (
    attendance_id INT PRIMARY KEY AUTO_INCREMENT,
    employee_id INT NOT NULL,
    check_in_time DATETIME NOT NULL,
    check_out_time DATETIME,
    total_hours DECIMAL(5,2),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);

-- 4. Bảng salaries (Bảng lương)
CREATE TABLE salaries (
    employee_id INT PRIMARY KEY,
    base_salary DECIMAL(10,2) NOT NULL,
    bonus DECIMAL(10,2) DEFAULT 0,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);

-- 5. Bảng salary_history (Lịch sử lương)
CREATE TABLE salary_history (
    history_id INT PRIMARY KEY AUTO_INCREMENT,
    employee_id INT NOT NULL,
    old_salary DECIMAL(10,2),
    new_salary DECIMAL(10,2),
    change_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reason TEXT,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);


-- Trigger BEFORE INSERT thêm đuôi @company
DELIMITER $$
CREATE TRIGGER before_insert_employee
BEFORE INSERT
ON employees
FOR EACH ROW
BEGIN
    IF NEW.email NOT LIKE '%@company.com' THEN
        SET NEW.email =
        CONCAT(NEW.email,'@company.com');
    END IF;
END$$
DELIMITER ;

-- trigger after insert tự tạo bảng lương
DELIMITER $$
CREATE TRIGGER after_insert_employee
AFTER INSERT
ON employees
FOR EACH ROW
BEGIN
    INSERT INTO salaries
    (
        employee_id,
        base_salary,
        bonus
    )
    VALUES
    (
        NEW.employee_id,
        10000.00,
        0
    );
END$$
DELIMITER ;

-- kiểm thử 
INSERT INTO employees
(
name,
email,
phone,
hire_date,
department_id
)

VALUES
(
'Tran Van B',
'tranb',
'0911111111',
'2025-07-20',
2
);

SELECT * FROM salaries;


--trigger khi cập nhập checkout time thì tự tính total hours
DELIMITER $$
CREATE TRIGGER before_update_attendance
BEFORE UPDATE
ON attendance
FOR EACH ROW
BEGIN
    IF NEW.check_out_time IS NOT NULL THEN
        SET NEW.total_hours =
        TIMESTAMPDIFF
        (
            MINUTE,
            NEW.check_in_time,
            NEW.check_out_time
        )/60;
    END IF;
END$$
DELIMITER ;


--xóa trigger
DROP TRIGGER IF EXISTS before_insert_employee;

DROP TRIGGER IF EXISTS after_insert_employee;

DROP TRIGGER IF EXISTS before_update_attendance;