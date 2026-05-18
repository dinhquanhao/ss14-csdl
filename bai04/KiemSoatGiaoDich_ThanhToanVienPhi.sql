-- =========================================================
-- BÀI TẬP: KIỂM SOÁT GIAO DỊCH THANH TOÁN VIỆN PHÍ
-- =========================================================


/*
=========================================================
PHẦN A: PHÂN TÍCH & ĐỀ XUẤT ĐA GIẢI PHÁP
=========================================================

1. ĐỊNH NGHĨA INPUT / OUTPUT

Đầu vào:
    - p_patient_id      : Mã bệnh nhân
    - p_payment_amount  : Số tiền thanh toán

Đầu ra:
    - p_message         : Thông báo trạng thái

Loại tham số:
    - IN  : nhận dữ liệu đầu vào
    - OUT : trả thông báo kết quả xử lý


=========================================================
2. ĐỀ XUẤT 2 CHIẾN LƯỢC
=========================================================

CHIẾN LƯỢC 1:
Chạy trực tiếp lệnh UPDATE và chỉ sử dụng
cơ chế Exception mặc định của Database.

Cách hoạt động:
    - Trừ tiền ví
    - Giảm công nợ
    - Nếu lỗi SQL xảy ra thì rollback


Ưu điểm:
    - Code ngắn
    - Triển khai nhanh

Nhược điểm:
    - Không kiểm tra logic nghiệp vụ trước
    - Có thể bị âm số dư ví
    - Dễ phát sinh dữ liệu sai nếu điều kiện đầu vào không hợp lệ



---------------------------------------------------------

CHIẾN LƯỢC 2:
Truy xuất và đối chiếu dữ liệu trước khi cập nhật.

Cách hoạt động:
    - Kiểm tra số tiền > 0
    - Kiểm tra số dư ví đủ hay không
    - Chỉ cho phép transaction tiếp tục khi dữ liệu hợp lệ
    - Nếu vi phạm:
        + rollback
        + trả thông báo lỗi


Ưu điểm:
    - An toàn dữ liệu cao
    - Ngăn lỗi logic nghiệp vụ
    - Không phát sinh âm ví
    - Đảm bảo tính toàn vẹn dữ liệu

Nhược điểm:
    - Code dài hơn
    - Tốn thêm bước kiểm tra


=========================================================
3. SO SÁNH & LỰA CHỌN
=========================================================

| Tiêu chí                | Chiến lược 1 | Chiến lược 2 |
|-------------------------|-------------|-------------|
| Kiểm tra dữ liệu trước  | Không       | Có          |
| Chặn âm số dư           | Không       | Có          |
| An toàn dữ liệu         | Trung bình  | Cao         |
| Độ tin cậy              | Thấp        | Cao         |
| Độ phức tạp             | Thấp        | Trung bình  |

=> LỰA CHỌN:
Triển khai CHIẾN LƯỢC 2 vì đảm bảo tính
an toàn và toàn vẹn dữ liệu tốt nhất.


=========================================================
PHẦN B: THIẾT KẾ & TRIỂN KHAI
=========================================================

1. THIẾT KẾ LUỒNG XỬ LÝ

Bước 1:
    START TRANSACTION

Bước 2:
    Kiểm tra số tiền thanh toán có hợp lệ (>0)

Bước 3:
    Lấy số dư ví hiện tại của bệnh nhân

Bước 4:
    Nếu số dư < số tiền thanh toán:
        - ROLLBACK
        - Trả thông báo lỗi

Bước 5:
    Nếu hợp lệ:
        - Trừ tiền trong ví
        - Giảm công nợ

Bước 6:
    COMMIT transaction

Bước 7:
    Trả thông báo thành công


=========================================================
2. TRIỂN KHAI PROCEDURE
=========================================================
*/

DROP PROCEDURE IF EXISTS OneClickPayment;

DELIMITER $$

CREATE PROCEDURE OneClickPayment(
    IN p_patient_id INT,
    IN p_payment_amount DECIMAL(10,2),
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_wallet_balance DECIMAL(10,2);

    -- Bắt lỗi SQL
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống khi thanh toán';
    END;

    START TRANSACTION;

    -- Kiểm tra số tiền hợp lệ
    IF p_payment_amount <= 0 THEN

        ROLLBACK;

        SET p_message = 'Lỗi: Số tiền thanh toán phải lớn hơn 0';

    ELSE

        -- Lấy số dư ví
        SELECT wallet_balance
        INTO v_wallet_balance
        FROM Patients
        WHERE patient_id = p_patient_id;

        -- Kiểm tra số dư
        IF v_wallet_balance < p_payment_amount THEN

            ROLLBACK;

            SET p_message = 'Lỗi: Số dư ví không đủ';

        ELSE

            -- Trừ tiền ví
            UPDATE Patients
            SET wallet_balance = wallet_balance - p_payment_amount
            WHERE patient_id = p_patient_id;

            -- Giảm công nợ
            UPDATE Patients
            SET debt = debt - p_payment_amount
            WHERE patient_id = p_patient_id;

            COMMIT;

            SET p_message = 'Thanh toán thành công';

        END IF;

    END IF;

END $$

DELIMITER ;


-- =========================================================
-- PHẦN 3: KIỂM THỬ
-- =========================================================

/*
Giả sử:
- Bệnh nhân mã 101
- Ví hiện tại = 1,000,000
- Công nợ = 500,000
*/


-- TEST 1: Giao dịch hợp lệ
CALL OneClickPayment(101, 200000, @msg);
SELECT @msg AS KetQua;


-- TEST 2: Số dư ví không đủ
CALL OneClickPayment(101, 5000000, @msg);
SELECT @msg AS KetQua;


-- TEST 3: Số tiền âm
CALL OneClickPayment(101, -50000, @msg);
SELECT @msg AS KetQua;

