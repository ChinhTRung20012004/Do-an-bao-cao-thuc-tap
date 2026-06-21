-- Test accounts:
-- admin@roomtro.com / Admin@123
-- chutro1@roomtro.com / Chutro@123
-- chutro2@roomtro.com / Chutro@123
-- nguoithue1@roomtro.com / Nguoithue@123
-- nguoithue2@roomtro.com / Nguoithue@123
-- nguoithue3@roomtro.com / Nguoithue@123
-- nguoithue4@roomtro.com / Nguoithue@123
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
('Admin Hệ thống', 'admin@roomtro.com', '$2a$10$Ig./SUusOJH5NyOvxYWVw.jeP6mhx/66QjONuC3zhl.MsLlJItpa2', '0909000001', 'admin'),
('Nguyễn Văn An', 'chutro1@roomtro.com', '$2a$10$2AO2rjG0dZy5o1xulQzwNu/q9Td749w11Q0.G0rWHK/HtW/UfDSIK', '0909000002', 'chu_tro'),
('Trần Thị Bình', 'chutro2@roomtro.com', '$2a$10$2AO2rjG0dZy5o1xulQzwNu/q9Td749w11Q0.G0rWHK/HtW/UfDSIK', '0909000003', 'chu_tro'),
('Lê Văn Cường', 'nguoithue1@roomtro.com', '$2a$10$p34JvyHdAxSSrJAT2X3n1.OpkkLd20HcvVtWrldxdSUfQOpuDv2Nu', '0909000004', 'nguoi_thue'),
('Phạm Thị Dung', 'nguoithue2@roomtro.com', '$2a$10$p34JvyHdAxSSrJAT2X3n1.OpkkLd20HcvVtWrldxdSUfQOpuDv2Nu', '0909000005', 'nguoi_thue'),
('Hoàng Văn Em', 'nguoithue3@roomtro.com', '$2a$10$p34JvyHdAxSSrJAT2X3n1.OpkkLd20HcvVtWrldxdSUfQOpuDv2Nu', '0909000006', 'nguoi_thue'),
('Vũ Thị Fương', 'nguoithue4@roomtro.com', '$2a$10$p34JvyHdAxSSrJAT2X3n1.OpkkLd20HcvVtWrldxdSUfQOpuDv2Nu', '0909000007', 'nguoi_thue');

INSERT INTO rooms (owner_id, name, price, status, description) VALUES
(2, 'Phòng 101', 2500000, 'da_thue', 'Phòng có máy lạnh, ban công rộng, view đẹp'),
(2, 'Phòng 102', 2000000, 'trong', 'Phòng thoáng mát, gần WC riêng'),
(2, 'Phòng 103', 1800000, 'bao_tri', 'Đang sửa chữa điện nước, dự kiến xong 30/6'),
(2, 'Phòng 201', 2200000, 'da_thue', 'Phòng rộng 25m2, có gác lửng'),
(2, 'Phòng 202', 2000000, 'trong', 'Phòng mới sơn, nội thất cơ bản'),
(3, 'Phòng A1', 3000000, 'da_thue', 'Phòng cao cấp, đầy đủ nội thất'),
(3, 'Phòng A2', 2800000, 'da_thue', 'Có máy lạnh, tủ lạnh, máy giặt'),
(3, 'Phòng A3', 2500000, 'trong', 'Phòng sạch sẽ, an ninh tốt'),
(3, 'Phòng A4', 2000000, 'bao_tri', 'Đang nâng cấp nội thất');

INSERT INTO tenants (user_id, room_id, contract_start, contract_end) VALUES
(4, 1, '2025-01-01', '2025-12-31'),
(5, 4, '2025-03-01', '2026-03-01'),
(6, 6, '2025-06-01', '2026-06-01'),
(7, 7, '2025-09-01', '2026-09-01');

INSERT INTO invoices (room_id, tenant_id, amount, month, status) VALUES
(1, 1, 2500000, '2026-01', 'da_thu'),
(1, 1, 2500000, '2026-02', 'da_thu'),
(1, 1, 2500000, '2026-03', 'da_thu'),
(1, 1, 2500000, '2026-04', 'da_thu'),
(1, 1, 2500000, '2026-05', 'da_thu'),
(1, 1, 2500000, '2026-06', 'chua_thu'),
(4, 2, 2200000, '2026-03', 'da_thu'),
(4, 2, 2200000, '2026-04', 'da_thu'),
(4, 2, 2200000, '2026-05', 'da_thu'),
(4, 2, 2200000, '2026-06', 'chua_thu'),
(6, 3, 3000000, '2026-04', 'da_thu'),
(6, 3, 3000000, '2026-05', 'da_thu'),
(6, 3, 3000000, '2026-06', 'chua_thu'),
(7, 4, 2800000, '2026-05', 'da_thu'),
(7, 4, 2800000, '2026-06', 'chua_thu');

INSERT INTO notifications (user_id, title, content) VALUES
(4, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, vui lòng thanh toán trước ngày 10/6'),
(4, 'Nhắc nhở hợp đồng', 'Hợp đồng của bạn sẽ hết hạn vào 31/12/2025, vui lòng liên hệ gia hạn'),
(5, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, số tiền 2.200.000đ'),
(6, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, số tiền 3.000.000đ'),
(7, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, số tiền 2.800.000đ'),
(2, 'Thanh toán mới', 'Lê Văn Cường vừa thanh toán hóa đơn tháng 5'),
(2, 'Khách thuê mới', 'Phạm Thị Dung đã ký hợp đồng phòng 201'),
(3, 'Thanh toán mới', 'Hoàng Văn Em vừa thanh toán hóa đơn tháng 5');

INSERT INTO reports (sender, content, status, post_title, reported_user) VALUES
('nguoithue1@roomtro.com', 'Chủ trọ không hoàn trả tiền cọc sau khi hết hợp đồng', 'cho_xu_ly', 'Phòng 101 - Nguyễn Văn An', 'chutro1@roomtro.com'),
('nguoithue2@roomtro.com', 'Phòng không đúng mô tả, thiếu máy lạnh như quảng cáo', 'da_xu_ly', 'Phòng 201 - Nguyễn Văn An', 'chutro1@roomtro.com'),
('nguoithue3@roomtro.com', 'Chủ trọ tự ý tăng giá điện nước vượt quy định', 'cho_xu_ly', 'Phòng A1 - Trần Thị Bình', 'chutro2@roomtro.com');