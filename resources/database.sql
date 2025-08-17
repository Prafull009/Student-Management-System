
CREATE DATABASE IF NOT EXISTS student_course_db;
USE student_course_db;

CREATE TABLE IF NOT EXISTS courses (
    course_id VARCHAR(36) PRIMARY KEY,
    course_name VARCHAR(255) NOT NULL,
    course_code VARCHAR(20) UNIQUE NOT NULL,
    course_duration INTEGER NOT NULL COMMENT 'Duration in months',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS students (
    student_id VARCHAR(36) PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    enrollment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    course_id VARCHAR(36),
    FOREIGN KEY (course_id) REFERENCES courses(course_id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS users (
    user_id VARCHAR(36) PRIMARY KEY,
    username VARCHAR(80) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'student',
    student_id VARCHAR(36),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (student_id) REFERENCES students(student_id) ON DELETE CASCADE
);

CREATE INDEX idx_students_course_id ON students(course_id);
CREATE INDEX idx_students_email ON students(email);
CREATE INDEX idx_courses_code ON courses(course_code);
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_users_student_id ON users(student_id);

DELIMITER //

CREATE PROCEDURE sp_insert_student_with_course(
    IN p_student_id VARCHAR(36),
    IN p_name VARCHAR(255),
    IN p_email VARCHAR(255),
    IN p_phone VARCHAR(20),
    IN p_course_id VARCHAR(36)
)
BEGIN
    DECLARE course_exists INT DEFAULT 0;
    DECLARE email_exists INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO email_exists FROM students WHERE email = p_email;
    IF email_exists > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email already exists';
    END IF;

    IF p_course_id IS NOT NULL THEN
        SELECT COUNT(*) INTO course_exists FROM courses WHERE course_id = p_course_id;
        IF course_exists = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Course not found';
        END IF;
    END IF;

    INSERT INTO students (student_id, name, email, phone, course_id, enrollment_date)
    VALUES (p_student_id, p_name, p_email, p_phone, p_course_id, NOW());

    COMMIT;
    SELECT 'Student inserted successfully' AS message;
END//

CREATE PROCEDURE sp_update_student_with_course(
    IN p_student_id VARCHAR(36),
    IN p_name VARCHAR(255),
    IN p_email VARCHAR(255),
    IN p_phone VARCHAR(20),
    IN p_course_id VARCHAR(36)
)
BEGIN
    DECLARE student_exists INT DEFAULT 0;
    DECLARE course_exists INT DEFAULT 0;
    DECLARE email_exists INT DEFAULT 0;
    DECLARE current_email VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*), email INTO student_exists, current_email 
    FROM students WHERE student_id = p_student_id;
    
    IF student_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student not found';
    END IF;

    IF p_email != current_email THEN
        SELECT COUNT(*) INTO email_exists FROM students WHERE email = p_email;
        IF email_exists > 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email already exists';
        END IF;
    END IF;

    IF p_course_id IS NOT NULL THEN
        SELECT COUNT(*) INTO course_exists FROM courses WHERE course_id = p_course_id;
        IF course_exists = 0 THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Course not found';
        END IF;
    END IF;

    UPDATE students 
    SET name = COALESCE(p_name, name),
        email = COALESCE(p_email, email),
        phone = COALESCE(p_phone, phone),
        course_id = p_course_id
    WHERE student_id = p_student_id;

    COMMIT;
    SELECT 'Student updated successfully' AS message;
END//

CREATE PROCEDURE sp_delete_student_safe(
    IN p_student_id VARCHAR(36),
    IN p_restrict_if_enrolled BOOLEAN DEFAULT FALSE
)
BEGIN
    DECLARE student_exists INT DEFAULT 0;
    DECLARE has_course INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*), COUNT(course_id) INTO student_exists, has_course 
    FROM students WHERE student_id = p_student_id;
    
    IF student_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Student not found';
    END IF;

    IF p_restrict_if_enrolled = TRUE AND has_course > 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot delete student who is enrolled in a course';
    END IF;

    DELETE FROM users WHERE student_id = p_student_id;

    DELETE FROM students WHERE student_id = p_student_id;

    COMMIT;
    SELECT 'Student deleted successfully' AS message;
END//

CREATE PROCEDURE sp_get_students_with_courses()
BEGIN
    SELECT 
        s.student_id,
        s.name AS student_name,
        s.email,
        s.phone,
        s.enrollment_date,
        c.course_id,
        c.course_name,
        c.course_code,
        c.course_duration
    FROM students s
    LEFT JOIN courses c ON s.course_id = c.course_id
    ORDER BY s.enrollment_date DESC;
END//

CREATE PROCEDURE sp_get_students_by_course(
    IN p_course_id VARCHAR(36)
)
BEGIN
    DECLARE course_exists INT DEFAULT 0;
    
    SELECT COUNT(*) INTO course_exists FROM courses WHERE course_id = p_course_id;
    IF course_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Course not found';
    END IF;

    SELECT 
        s.student_id,
        s.name AS student_name,
        s.email,
        s.phone,
        s.enrollment_date,
        c.course_name,
        c.course_code,
        c.course_duration
    FROM students s
    INNER JOIN courses c ON s.course_id = c.course_id
    WHERE s.course_id = p_course_id
    ORDER BY s.enrollment_date DESC;
END//

CREATE PROCEDURE sp_bulk_student_operations(
    IN p_operation VARCHAR(20),
    IN p_data JSON
)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE i INT DEFAULT 0;
    DECLARE record_count INT;
    DECLARE current_record JSON;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SET record_count = JSON_LENGTH(p_data);

    WHILE i < record_count DO
        SET current_record = JSON_EXTRACT(p_data, CONCAT('$[', i, ']'));
        
        CASE p_operation
            WHEN 'create' THEN
                CALL sp_insert_student_with_course(
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.student_id')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.name')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.email')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.phone')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.course_id'))
                );
            WHEN 'update' THEN
                CALL sp_update_student_with_course(
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.student_id')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.name')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.email')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.phone')),
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.course_id'))
                );
            WHEN 'delete' THEN
                CALL sp_delete_student_safe(
                    JSON_UNQUOTE(JSON_EXTRACT(current_record, '$.student_id')),
                    FALSE
                );
        END CASE;
        
        SET i = i + 1;
    END WHILE;

    COMMIT;
    SELECT CONCAT('Bulk ', p_operation, ' operation completed for ', record_count, ' records') AS message;
END//

CREATE PROCEDURE sp_get_dashboard_stats()
BEGIN
    DECLARE total_students INT DEFAULT 0;
    DECLARE total_courses INT DEFAULT 0;
    DECLARE enrolled_students INT DEFAULT 0;
    
    SELECT COUNT(*) INTO total_students FROM students;
    SELECT COUNT(*) INTO total_courses FROM courses;
    SELECT COUNT(*) INTO enrolled_students FROM students WHERE course_id IS NOT NULL;
    
    SELECT 
        total_students,
        total_courses,
        enrolled_students,
        (total_students - enrolled_students) AS unenrolled_students;
END//

CREATE FUNCTION fn_get_course_enrollment_count(p_course_id VARCHAR(36))
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE enrollment_count INT DEFAULT 0;
    SELECT COUNT(*) INTO enrollment_count 
    FROM students 
    WHERE course_id = p_course_id;
    RETURN enrollment_count;
END//

CREATE PROCEDURE sp_transfer_students_between_courses(
    IN p_from_course_id VARCHAR(36),
    IN p_to_course_id VARCHAR(36)
)
BEGIN
    DECLARE from_course_exists INT DEFAULT 0;
    DECLARE to_course_exists INT DEFAULT 0;
    DECLARE students_transferred INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO from_course_exists FROM courses WHERE course_id = p_from_course_id;
    SELECT COUNT(*) INTO to_course_exists FROM courses WHERE course_id = p_to_course_id;
    
    IF from_course_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Source course not found';
    END IF;
    
    IF to_course_exists = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Target course not found';
    END IF;

    UPDATE students 
    SET course_id = p_to_course_id 
    WHERE course_id = p_from_course_id;
    
    SET students_transferred = ROW_COUNT();

    COMMIT;
    SELECT CONCAT(students_transferred, ' students transferred successfully') AS message;
END//

DELIMITER ;

INSERT IGNORE INTO courses (course_id, course_name, course_code, course_duration) VALUES
(UUID(), 'Python Programming Fundamentals', 'PY101', 6),
(UUID(), 'Full Stack Web Development', 'WD201', 8),
(UUID(), 'Data Science and Analytics', 'DS301', 12),
(UUID(), 'Machine Learning Engineering', 'ML401', 10),
(UUID(), 'DevOps and Cloud Computing', 'DC501', 7);

SET @course1 = (SELECT course_id FROM courses WHERE course_code = 'PY101' LIMIT 1);
SET @course2 = (SELECT course_id FROM courses WHERE course_code = 'WD201' LIMIT 1);
SET @course3 = (SELECT course_id FROM courses WHERE course_code = 'DS301' LIMIT 1);

INSERT IGNORE INTO students (student_id, name, email, phone, course_id) VALUES
(UUID(), 'John Doe', 'john.doe@email.com', '+1234567890', @course1),
(UUID(), 'Jane Smith', 'jane.smith@email.com', '+1234567891', @course1),
(UUID(), 'Mike Johnson', 'mike.johnson@email.com', '+1234567892', @course2),
(UUID(), 'Sarah Wilson', 'sarah.wilson@email.com', '+1234567893', @course2),
(UUID(), 'David Brown', 'david.brown@email.com', '+1234567894', @course3),
(UUID(), 'Lisa Davis', 'lisa.davis@email.com', '+1234567895', NULL);

CREATE OR REPLACE VIEW vw_students_with_courses AS
SELECT 
    s.student_id,
    s.name AS student_name,
    s.email,
    s.phone,
    s.enrollment_date,
    c.course_id,
    c.course_name,
    c.course_code,
    c.course_duration,
    CASE WHEN c.course_id IS NOT NULL THEN 'Enrolled' ELSE 'Not Enrolled' END AS enrollment_status
FROM students s
LEFT JOIN courses c ON s.course_id = c.course_id;

CREATE OR REPLACE VIEW vw_course_enrollment_summary AS
SELECT 
    c.course_id,
    c.course_name,
    c.course_code,
    c.course_duration,
    COUNT(s.student_id) AS enrolled_students,
    c.created_at
FROM courses c
LEFT JOIN students s ON c.course_id = s.course_id
GROUP BY c.course_id, c.course_name, c.course_code, c.course_duration, c.created_at;

CREATE TABLE IF NOT EXISTS audit_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    table_name VARCHAR(50) NOT NULL,
    operation VARCHAR(10) NOT NULL,
    record_id VARCHAR(36) NOT NULL,
    old_values JSON,
    new_values JSON,
    changed_by VARCHAR(36),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //
CREATE TRIGGER tr_student_update_audit
    AFTER UPDATE ON students
    FOR EACH ROW
BEGIN
    INSERT INTO audit_log (table_name, operation, record_id, old_values, new_values)
    VALUES (
        'students',
        'UPDATE',
        NEW.student_id,
        JSON_OBJECT(
            'name', OLD.name,
            'email', OLD.email,
            'phone', OLD.phone,
            'course_id', OLD.course_id
        ),
        JSON_OBJECT(
            'name', NEW.name,
            'email', NEW.email,
            'phone', NEW.phone,
            'course_id', NEW.course_id
        )
    );
END//
DELIMITER ;

CREATE INDEX idx_students_enrollment_date ON students(enrollment_date);
CREATE INDEX idx_courses_duration ON courses(course_duration);
CREATE INDEX idx_audit_log_table_operation ON audit_log(table_name, operation);

SHOW TABLES;