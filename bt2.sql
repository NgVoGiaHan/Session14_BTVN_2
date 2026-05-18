/* PHẦN A: PHÂN TÍCH LÝ THUYẾT

Giải thích tính chất ACID bị vi phạm:
Sự cố bệnh nhân bị lơ lửng không có giường do lỗi máy chủ đang vi phạm tính Consistency (Tính nhất quán) 
và tính Atomicity (Tính nguyên tử) trong nguyên lý ACID. Hệ thống không bảo đảm được dữ liệu chuyển đổi 
từ trạng thái hợp lệ này sang trạng thái hợp lệ khác, khiến dữ liệu bị sai lệch với thực tế tại bệnh viện.
*/

-- PHẦN B: CẤU TRÚC BẢNG, DỮ LIỆU MẪU VÀ STORED PROCEDURE MỚI

CREATE DATABASE IF NOT EXISTS RikkeiClinicDB;
USE RikkeiClinicDB;

-- 1. Tạo cấu trúc các bảng liên quan
CREATE TABLE IF NOT EXISTS Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL,
    date_of_birth DATE
);

CREATE TABLE IF NOT EXISTS Departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS Beds (
    bed_id INT PRIMARY KEY,
    dept_id INT NOT NULL,
    patient_id INT DEFAULT NULL,
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- 2. Làm sạch và chèn dữ liệu kiểm thử
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE Beds;
TRUNCATE TABLE Departments;
TRUNCATE TABLE Patients;
SET FOREIGN_KEY_CHECKS = 1;

INSERT INTO Patients (patient_id, full_name, phone, date_of_birth) VALUES
(1, 'Nguyen Van An', '0901111222', '1990-05-15');

INSERT INTO Departments (dept_id, dept_name) VALUES
(1, 'Khoa Ngoai'),
(2, 'Khoa Noi');

-- Bệnh nhân 1 ban đầu nằm giường 101, giường 201 đang trống
INSERT INTO Beds (bed_id, dept_id, patient_id) VALUES
(101, 1, 1),
(201, 2, NULL);


-- 3. Xóa procedure cũ và viết lại procedure có transaction bảo vệ
DROP PROCEDURE IF EXISTS TransferBed;

DELIMITER $$

CREATE PROCEDURE TransferBed (
    IN p_patient_id INT,
    IN p_new_bed_id INT
)
BEGIN
    -- Khai báo bộ xử lý ngoại lệ để hoàn nguyên dữ liệu khi có sự cố
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Giao dich chuyen giuong that bai. Du lieu da duoc hoan nguyen!';
    END;

    -- Bắt đầu khối giao dịch
    START TRANSACTION;

    -- Thao tác 1: Giải phóng giường cũ của bệnh nhân
    UPDATE Beds 
    SET patient_id = NULL 
    WHERE patient_id = p_patient_id;

    -- Thao tác 2: Gán bệnh nhân vào giường mới
    UPDATE Beds 
    SET patient_id = p_patient_id 
    WHERE bed_id = p_new_bed_id;

    -- Xác nhận toàn bộ giao dịch thành công
    COMMIT;

END $$

DELIMITER ;


-- 4. CHẠY KIỂM THỬ (TEST CASE)

-- Tiến hành chuyển bệnh nhân 1 sang giường mới có mã số 201
CALL TransferBed(1, 201);

-- Kiểm tra kết quả (Giường 101 phải trống NULL, giường 201 phải có mã bệnh nhân là 1)
SELECT * FROM Beds;