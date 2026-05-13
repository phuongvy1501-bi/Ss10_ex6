-- 1. Khởi tạo bảng Patients
CREATE TABLE Patients (
    Patient_ID CHAR(5) PRIMARY KEY,          -- Ví dụ: BN001
    Full_Name VARCHAR(100) NOT NULL,
    Admission_Time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Khởi tạo bảng Vitals_Logs
CREATE TABLE Vitals_Logs (
    Log_ID INT AUTO_INCREMENT PRIMARY KEY,
    Patient_ID CHAR(5),
    Heart_Rate INT CHECK (Heart_Rate > 0),   -- Nhịp tim phải > 0
    Blood_Pressure VARCHAR(20),              -- Ví dụ: "120/80"
    Record_Time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (Patient_ID) REFERENCES Patients(Patient_ID)
);

-- 3. Tạo Composite Index để tối ưu truy vấn
CREATE INDEX idx_patient_time ON Vitals_Logs(Patient_ID, Record_Time);

-- 4. Tạo View Dashboard
CREATE VIEW ER_Dashboard_View AS
SELECT p.Patient_ID,
       p.Full_Name,
       COALESCE(v.Heart_Rate, 'Pending') AS Heart_Rate,
       v.Blood_Pressure,
       CASE 
            WHEN v.Heart_Rate > 120 OR v.Heart_Rate < 50 THEN 'CRITICAL'
            ELSE 'STABLE'
       END AS Urgency_Level,
       v.Record_Time
FROM Patients p
LEFT JOIN (
    -- Lấy bản ghi mới nhất cho từng bệnh nhân
    SELECT vl.Patient_ID, vl.Heart_Rate, vl.Blood_Pressure, vl.Record_Time
    FROM Vitals_Logs vl
    INNER JOIN (
        SELECT Patient_ID, MAX(Record_Time) AS LatestTime
        FROM Vitals_Logs
        GROUP BY Patient_ID
    ) latest ON vl.Patient_ID = latest.Patient_ID AND vl.Record_Time = latest.LatestTime
) v ON p.Patient_ID = v.Patient_ID;

-- 5. Kiểm thử dữ liệu
-- Truy vấn Dashboard
SELECT * FROM ER_Dashboard_View;
-- # Kết quả: Hiển thị tất cả bệnh nhân, kể cả người chưa có dữ liệu (Heart_Rate = 'Pending').
-- # Nếu Heart_Rate >120 hoặc <50 => Urgency_Level='CRITICAL', ngược lại 'STABLE'.

-- Thử UPDATE trực tiếp trên View
UPDATE ER_Dashboard_View
SET Heart_Rate = 200
WHERE Patient_ID = 'BN001';
-- # Kết quả: Lỗi, CSDL từ chối vì View có hàm gộp/logic => Read-only.

-- Thử INSERT trực tiếp vào View
INSERT INTO ER_Dashboard_View (Patient_ID, Full_Name, Heart_Rate, Blood_Pressure)
VALUES ('BN999', 'Test Patient', 80, '120/80');
-- # Kết quả: Lỗi, CSDL từ chối => View chỉ đọc, không cho phép ghi.
