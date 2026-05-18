-- Phần A: Phân tích
-- Trường hợp bệnh nhân bị “mất tích” khỏi cả giường cũ và giường mới
-- đang vi phạm tính chất Atomicity (Tính nguyên tử) trong ACID.
-- Vì việc chuyển giường phải được thực hiện như một giao dịch thống nhất:
-- hoặc hoàn thành toàn bộ, hoặc nếu lỗi thì phải quay về trạng thái ban đầu.

-- Phần B: Sửa chữa mã nguồn

-- Xóa Stored Procedure cũ
DROP PROCEDURE IF EXISTS TransferBed;

DELIMITER $$

-- Tạo lại Stored Procedure mới
CREATE PROCEDURE TransferBed(
    IN p_patient_id INT,
    IN p_old_bed_id INT,
    IN p_new_bed_id INT
)
BEGIN

    -- Nếu xảy ra lỗi thì rollback toàn bộ giao dịch
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
    END;

    -- Bắt đầu transaction
    START TRANSACTION;

    -- Bước 1: Giải phóng giường cũ
    UPDATE Beds
    SET status = 'EMPTY',
        patient_id = NULL
    WHERE bed_id = p_old_bed_id;

    -- Bước 2: Gán bệnh nhân vào giường mới
    UPDATE Beds
    SET status = 'OCCUPIED',
        patient_id = p_patient_id
    WHERE bed_id = p_new_bed_id;

    -- Hoàn tất giao dịch
    COMMIT;

END $$

DELIMITER ;
