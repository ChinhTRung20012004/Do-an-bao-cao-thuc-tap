-- Test accounts:
-- admin@roomtro.com / Demo@123
-- chutro@roomtro.com / Demo@123
-- nguoithue@roomtro.com / Demo@123
USE roomtro;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE reports;
TRUNCATE TABLE notifications;
TRUNCATE TABLE invoices;
TRUNCATE TABLE tenants;
TRUNCATE TABLE rooms;
TRUNCATE TABLE users;
SET FOREIGN_KEY_CHECKS = 1;

INSERT INTO users (name, email, password, phone, role) VALUES
('Admin Demo', 'admin@roomtro.com', '$2a$10$Y3.Cuq91WoNLa0fphVW2H.HzueICsDy5uSUi2UBKrX5twEpmAM5Xy', '0909000001', 'admin'),
('Chủ trọ Demo', 'chutro@roomtro.com', '$2a$10$im9iT367vErYC47rFint8ePSBjVN4uSIhN/hVnsO805E.n0AHJZUe', '0909000002', 'chu_tro'),
('Người thuê Demo', 'nguoithue@roomtro.com', '$2a$10$ZgiE6edHqCRYcmDaE4XRIuEuQrPLkcp835UvIHfcVAuUZGRGdj0e.', '0909000003', 'nguoi_thue');

INSERT INTO rooms (owner_id, name, price, status, description) VALUES
(2, 'Phòng 101', 2500000, 'trong', 'Phòng demo để test nhanh');

INSERT INTO tenants (user_id, room_id, contract_start, contract_end) VALUES
(3, 1, '2026-01-01', '2026-12-31');

INSERT INTO invoices (room_id, tenant_id, amount, month, status) VALUES
(1, 1, 2500000, '2026-06', 'chua_thu');