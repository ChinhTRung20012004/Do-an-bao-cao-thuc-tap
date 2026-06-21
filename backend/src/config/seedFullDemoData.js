require('dotenv').config();

const bcrypt = require('bcryptjs');
const { pool } = require('./db');

async function seedFullDemoData() {
  const adminPasswordHash = await bcrypt.hash('Admin@123', 10);
  const ownerPasswordHash = await bcrypt.hash('Chutro@123', 10);
  const tenantPasswordHash = await bcrypt.hash('Nguoithue@123', 10);

  await pool.query(`
    CREATE TABLE IF NOT EXISTS reports (
      id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
      sender VARCHAR(191) NOT NULL,
      content TEXT NOT NULL,
      status ENUM('cho_xu_ly', 'da_xu_ly') NOT NULL DEFAULT 'cho_xu_ly',
      post_title VARCHAR(255) NOT NULL,
      reported_user VARCHAR(191) NOT NULL,
      resolved_at DATETIME NULL DEFAULT NULL,
      created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
      PRIMARY KEY (id),
      KEY idx_reports_status (status),
      KEY idx_reports_created_at (created_at)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
  `);

  await pool.query('SET FOREIGN_KEY_CHECKS = 0');
  await pool.query('TRUNCATE TABLE reports');
  await pool.query('TRUNCATE TABLE notifications');
  await pool.query('TRUNCATE TABLE invoices');
  await pool.query('TRUNCATE TABLE tenants');
  await pool.query('TRUNCATE TABLE rooms');
  await pool.query('TRUNCATE TABLE users');
  await pool.query('SET FOREIGN_KEY_CHECKS = 1');

  await pool.query(
    `INSERT INTO users (name, email, password, phone, role) VALUES
    (?, ?, ?, ?, ?),
    (?, ?, ?, ?, ?),
    (?, ?, ?, ?, ?),
    (?, ?, ?, ?, ?),
    (?, ?, ?, ?, ?),
    (?, ?, ?, ?, ?),
    (?, ?, ?, ?, ?)`,
    [
      'Admin Hệ thống', 'admin@roomtro.com', adminPasswordHash, '0909000001', 'admin',
      'Nguyễn Văn An', 'chutro1@roomtro.com', ownerPasswordHash, '0909000002', 'chu_tro',
      'Trần Thị Bình', 'chutro2@roomtro.com', ownerPasswordHash, '0909000003', 'chu_tro',
      'Lê Văn Cường', 'nguoithue1@roomtro.com', tenantPasswordHash, '0909000004', 'nguoi_thue',
      'Phạm Thị Dung', 'nguoithue2@roomtro.com', tenantPasswordHash, '0909000005', 'nguoi_thue',
      'Hoàng Văn Em', 'nguoithue3@roomtro.com', tenantPasswordHash, '0909000006', 'nguoi_thue',
      'Vũ Thị Fương', 'nguoithue4@roomtro.com', tenantPasswordHash, '0909000007', 'nguoi_thue',
    ]
  );

  await pool.query(
    `INSERT INTO rooms (owner_id, name, price, status, description) VALUES
    (2, 'Phòng 101', 2500000, 'da_thue', 'Phòng có máy lạnh, ban công rộng, view đẹp'),
    (2, 'Phòng 102', 2000000, 'trong', 'Phòng thoáng mát, gần WC riêng'),
    (2, 'Phòng 103', 1800000, 'bao_tri', 'Đang sửa chữa điện nước, dự kiến xong 30/6'),
    (2, 'Phòng 201', 2200000, 'da_thue', 'Phòng rộng 25m2, có gác lửng'),
    (2, 'Phòng 202', 2000000, 'trong', 'Phòng mới sơn, nội thất cơ bản'),
    (3, 'Phòng A1', 3000000, 'da_thue', 'Phòng cao cấp, đầy đủ nội thất'),
    (3, 'Phòng A2', 2800000, 'da_thue', 'Có máy lạnh, tủ lạnh, máy giặt'),
    (3, 'Phòng A3', 2500000, 'trong', 'Phòng sạch sẽ, an ninh tốt'),
    (3, 'Phòng A4', 2000000, 'bao_tri', 'Đang nâng cấp nội thất')`
  );

  await pool.query(
    `INSERT INTO tenants (user_id, room_id, contract_start, contract_end) VALUES
    (4, 1, '2025-01-01', '2025-12-31'),
    (5, 4, '2025-03-01', '2026-03-01'),
    (6, 6, '2025-06-01', '2026-06-01'),
    (7, 7, '2025-09-01', '2026-09-01')`
  );

  await pool.query(
    `INSERT INTO invoices (room_id, tenant_id, amount, month, status) VALUES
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
    (7, 4, 2800000, '2026-06', 'chua_thu')`
  );

  await pool.query(
    `INSERT INTO notifications (user_id, title, content) VALUES
    (4, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, vui lòng thanh toán trước ngày 10/6'),
    (4, 'Nhắc nhở hợp đồng', 'Hợp đồng của bạn sẽ hết hạn vào 31/12/2025, vui lòng liên hệ gia hạn'),
    (5, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, số tiền 2.200.000đ'),
    (6, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, số tiền 3.000.000đ'),
    (7, 'Hóa đơn tháng 6/2026', 'Hóa đơn tháng 6 đã được tạo, số tiền 2.800.000đ'),
    (2, 'Thanh toán mới', 'Lê Văn Cường vừa thanh toán hóa đơn tháng 5'),
    (2, 'Khách thuê mới', 'Phạm Thị Dung đã ký hợp đồng phòng 201'),
    (3, 'Thanh toán mới', 'Hoàng Văn Em vừa thanh toán hóa đơn tháng 5')`
  );

  await pool.query(
    `INSERT INTO reports (sender, content, status, post_title, reported_user) VALUES
    ('nguoithue1@roomtro.com', 'Chủ trọ không hoàn trả tiền cọc sau khi hết hợp đồng', 'cho_xu_ly', 'Phòng 101 - Nguyễn Văn An', 'chutro1@roomtro.com'),
    ('nguoithue2@roomtro.com', 'Phòng không đúng mô tả, thiếu máy lạnh như quảng cáo', 'da_xu_ly', 'Phòng 201 - Nguyễn Văn An', 'chutro1@roomtro.com'),
    ('nguoithue3@roomtro.com', 'Chủ trọ tự ý tăng giá điện nước vượt quy định', 'cho_xu_ly', 'Phòng A1 - Trần Thị Bình', 'chutro2@roomtro.com')`
  );

  const [userRows] = await pool.query('SELECT id, name, email, phone, role FROM users ORDER BY id');
  const [roomRows] = await pool.query('SELECT id, owner_id, name, price, status FROM rooms ORDER BY id');
  const [tenantRows] = await pool.query('SELECT id, user_id, room_id, contract_start, contract_end FROM tenants ORDER BY id');
  const [invoiceRows] = await pool.query('SELECT id, room_id, tenant_id, amount, month, status FROM invoices ORDER BY id');
  const [notificationRows] = await pool.query('SELECT id, user_id, title, content FROM notifications ORDER BY id');
  const [reportRows] = await pool.query('SELECT id, sender, content, status, post_title, reported_user FROM reports ORDER BY id');

  console.log('Seeded demo data successfully.');
  console.log('Users:', userRows.length);
  console.log('Rooms:', roomRows.length);
  console.log('Tenants:', tenantRows.length);
  console.log('Invoices:', invoiceRows.length);
  console.log('Notifications:', notificationRows.length);
  console.log('Reports:', reportRows.length);
}

seedFullDemoData()
  .catch((error) => {
    console.error('Failed to seed full demo data:');
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await pool.end();
  });