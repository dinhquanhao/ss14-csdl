-- =========================================================
-- BÀI TẬP: KIỂM SOÁT GIAO DỊCH CẤP PHÁT THUỐC
-- =========================================================

/*
PHẦN 1: XÁC ĐỊNH ĐẦU VÀO / ĐẦU RA

1. Đầu vào:
   - p_patient_id : Mã bệnh nhân
   - p_medicine_id : Mã thuốc
   - p_quantity : Số lượng cấp phát

2. Đầu ra:
   - p_message : Chuỗi thông báo trạng thái xử lý

3. Loại tham số phù hợp:
   - IN  : dùng để nhận dữ liệu đầu vào
   - OUT : dùng để trả về thông báo trạng thái
*/


/*
PHẦN 2: GIẢI PHÁP KIỂM SOÁT GIAO DỊCH

Các bước thực hiện:

Bước 1:
    Bắt đầu transaction.

Bước 2:
    Kiểm tra số lượng tồn kho hiện tại.

Bước 3:
    Nếu tồn kho < số lượng yêu cầu:
        - Rollback toàn bộ
        - Trả về thông báo:
          "Lỗi: Số lượng tồn kho không đủ"

Bước 4:
    Nếu đủ hàng:
        - Trừ số lượng trong kho
        - Tính tiền thuốc
        - Cộng vào công nợ bệnh nhân

Bước 5:
    Commit transaction.

Bước 6:
    Trả về:
    "Đã cấp phát thành công"
*/


-- =========================================================
-- TẠO STORED PROCEDURE
-- =========================================================

DROP PROCEDURE IF EXISTS DispenseMedicine;

DELIMITER $$

CREATE PROCEDURE DispenseMedicine(
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);

    -- Nếu có lỗi SQL thì rollback
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống khi cấp phát thuốc';
    END;

    START TRANSACTION;

    -- Lấy tồn kho và đơn giá
    SELECT stock_quantity, unit_price
    INTO v_stock, v_price
    FROM Medicines
    WHERE medicine_id = p_medicine_id;

    -- Kiểm tra tồn kho
    IF v_stock < p_quantity THEN

        ROLLBACK;

        SET p_message = 'Lỗi: Số lượng tồn kho không đủ';

    ELSE

        -- Trừ kho
        UPDATE Medicines
        SET stock_quantity = stock_quantity - p_quantity
        WHERE medicine_id = p_medicine_id;

        -- Tính tổng tiền
        SET v_total = p_quantity * v_price;

        -- Cộng công nợ cho bệnh nhân
        UPDATE Patients
        SET debt = debt + v_total
        WHERE patient_id = p_patient_id;

        COMMIT;

        SET p_message = 'Đã cấp phát thành công';

    END IF;

END $$

DELIMITER ;


-- =========================================================
-- KIỂM THỬ
-- =========================================================

/*
Giả sử:
- Thuốc mã 1 còn tồn kho = 20
- Đơn giá = 50000
*/


-- TEST 1: Cấp phát hợp lệ
CALL DispenseMedicine(101, 1, 5, @msg);
SELECT @msg AS KetQua;


-- TEST 2: Vượt quá tồn kho
CALL DispenseMedicine(101, 1, 100, @msg);
SELECT @msg AS KetQua;

