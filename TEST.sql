
-- 1. Tạo và sử dụng Cơ sở dữ liệu
CREATE DATABASE IF NOT EXISTS StudentManagement;
USE StudentManagement;

-- 2. Xóa các bảng cũ nếu đã tồn tại theo đúng thứ tự ràng buộc khóa ngoại
DROP TABLE IF EXISTS grade_log;
DROP TABLE IF EXISTS grades;
DROP TABLE IF EXISTS subjects;
DROP TABLE IF EXISTS students;

-- 3. Tạo bảng students (Thông tin sinh viên)
CREATE TABLE students (
    student_id VARCHAR(5) PRIMARY KEY,
    full_name VARCHAR(50) NOT NULL,
    total_debt DECIMAL(10,2) DEFAULT 0.00
);

-- 4. Tạo bảng subjects (Môn học)
CREATE TABLE subjects (
    subject_id VARCHAR(5) PRIMARY KEY,
    subject_name VARCHAR(50) NOT NULL,
    credits INT,
    CONSTRAINT chk_credits CHECK (credits > 0)
);

-- 5. Tạo bảng grades (Điểm số)
CREATE TABLE grades (
    student_id VARCHAR(5),
    subject_id VARCHAR(5),
    score DECIMAL(4,2),
    PRIMARY KEY (student_id, subject_id), -- Khóa chính phức hợp
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id),
    CONSTRAINT chk_score CHECK (score BETWEEN 0 AND 10)
);

-- 6. Tạo bảng grade_log (Lịch sử sửa điểm)
CREATE TABLE grade_log (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    student_id VARCHAR(5),
    old_score DECIMAL(4,2),
    new_score DECIMAL(4,2),
    change_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);

-- Chèn dữ liệu mẫu cho bảng Sinh viên (students)
INSERT INTO students (student_id, full_name, total_debt) VALUES 
('SV01', 'Le Hoang Nam', 3500000.00), -- Phục vụ cho câu 4 (Đóng học phí)
('SV03', 'Tran Quoc Anh', 0.00),       -- Sinh viên sạch nợ
('SV04', 'Vu Phuong Thao', 1500000.00);

-- Chèn dữ liệu mẫu cho bảng Môn học (subjects)
INSERT INTO subjects (subject_id, subject_name, credits) VALUES 
('SUB01', 'Database Systems', 3),
('SUB02', 'Java Programming', 4),
('SUB03', 'Web Development', 3);

-- Chèn dữ liệu mẫu cho bảng Điểm số (grades)
INSERT INTO grades (student_id, subject_id, score) VALUES 
('SV01', 'SUB01', 3.50),  -- Điểm < 4.0: Phục vụ test Câu 5 (Cho phép sửa điểm vì tạch môn)
('SV01', 'SUB02', 7.50),  -- Điểm >= 4.0: Phục vụ test Câu 5 (Chặn sửa điểm vì đã qua môn)
('SV04', 'SUB01', 5.00);

SELECT 'students' AS Table_Name, COUNT(*) AS Total_Rows FROM students
UNION ALL
SELECT 'subjects', COUNT(*) FROM subjects
UNION ALL
SELECT 'grades', COUNT(*) FROM grades
UNION ALL
SELECT 'grade_log', COUNT(*) FROM grade_log;

SELECT * FROM students;
SELECT * FROM subjects;
SELECT * FROM grades;
SELECT * FROM grade_log;


-- Cau 1: Nhà trường yêu cầu điểm số (score) nhập vào hệ thống phải luôn hợp lệ (từ 0 đến 10). 
-- Hãy viết một Trigger có tên tg_check_score chạy trước khi thêm (BEFORE INSERT) dữ liệu vào bảng grades.
-- Nếu người dùng nhập score < 0 thì tự động gán về 0.
-- Nếu người dùng nhập score > 10 thì tự động gán về 10.

DELIMITER $$

CREATE TRIGGER tg_check_score
BEFORE INSERT ON grades
FOR EACH ROW
BEGIN
    
    IF NEW.score < 0 THEN
        SET NEW.score = 0;
   
    ELSEIF NEW.score > 10 THEN
        SET NEW.score = 10;
    END IF;
END$$

DELIMITER ;

-- Cau 2: Viết một đoạn script sử dụng Transaction để thêm một sinh viên mới. 
-- Yêu cầu đảm bảo tính trọn vẹn "All or Nothing" của dữ liệu: Bắt đầu Transaction.
-- Thêm sinh viên mới vào bảng students: student_id = 'SV02', full_name = 'Ha Bich Ngoc'.
-- Cập nhật nợ học phí (total_debt) cho sinh viên này là 5,000,000.
-- Xác nhận (COMMIT) Transaction.

START TRANSACTION;

INSERT INTO students (student_id, full_name)
VALUES ('SV02', 'Ha Bich Ngoc');

UPDATE students
SET total_debt = 5000000.00
WHERE student_id = 'SV02';

COMMIT;

-- Câu 3: Để chống tiêu cực trong thi cử, mọi hành động sửa đổi điểm số cần được ghi lại. 
-- Hãy viết Trigger tên tg_log_grade_update chạy sau khi cập nhật (AFTER UPDATE) trên bảng grades.
-- Yêu cầu: Khi điểm số thay đổi, hãy tự động chèn một dòng vào bảng grade_log với các thông tin: 
-- student_id, old_score (lấy từ OLD), new_score (lấy từ NEW), và change_date là thời gian hiện tại (NOW()).

DELIMITER $$

CREATE TRIGGER tg_log_grade_update
AFTER UPDATE ON grades
FOR EACH ROW
BEGIN
    IF OLD.score <> NEW.score THEN
        INSERT INTO grade_log (student_id, old_score, new_score, change_date)
        VALUES (OLD.student_id, OLD.score, NEW.score, NOW());
	END IF;
END $$

DELIMITER ;

-- Câu 4: Viết một Stored Procedure đơn giản tên sp_pay_tuition thực hiện việc đóng học phí cho sinh viên 'SV01' với số tiền 2,000,000.
-- Bắt đầu Transaction.
-- Trừ 2,000,000 trong cột total_debt của bảng students (student_id = 'SV01').
-- Kiểm tra logic: Nếu sau khi trừ, total_debt < 0, hãy ROLLBACK để hủy bỏ. Ngược lại, hãy COMMIT.

DELIMITER $$

CREATE PROCEDURE sp_pay_tuition(
    IN p_student_id VARCHAR(5),
    IN p_amount_paid DECIMAL(10, 2)
)
BEGIN
    START TRANSACTION;

    UPDATE students
    SET total_debt = total_debt - p_amount_paid
    WHERE student_id = p_student_id;

    SELECT total_debt INTO @remaining_debt
    FROM students
    WHERE student_id = p_student_id;

    IF @remaining_debt < 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Giao dịch bị hủy bỏ ROLLBACK.';
    ELSE
        COMMIT;
    END IF;
END$$

DELIMITER ;

CALL sp_pay_tuition('SV01', 2000000.00);

-- Cau 5: 
DELIMITER $$

CREATE TRIGGER tg_prevent_pass_update
BEFORE UPDATE ON grades
FOR EACH ROW
BEGIN
    IF OLD.score >= 4.0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Không được phép sửa điểm cho sinh viên đã qua môn để đảm bảo tính minh bạch.';
    END IF;
END$$

DELIMITER ;


