require('dotenv').config();

const bcrypt = require('bcryptjs');
const { pool } = require('./db');

const DEMO_USERS = [
  {
    name: 'Admin Demo',
    email: 'admin@roomtro.com',
    password: 'Admin@123',
    phone: '0909000001',
    role: 'admin',
  },
  {
    name: 'Chủ trọ Demo',
    email: 'chutro@roomtro.com',
    password: 'ChuTro@123',
    phone: '0909000002',
    role: 'chu_tro',
  },
  {
    name: 'Người thuê Demo',
    email: 'nguoithue@roomtro.com',
    password: 'NguoiThue@123',
    phone: '0909000003',
    role: 'nguoi_thue',
  },
];

async function seedDemoUsers() {
  for (const user of DEMO_USERS) {
    const hashedPassword = await bcrypt.hash(user.password, 10);

    await pool.query(
      `
        INSERT INTO users (name, email, password, phone, role)
        VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
          name = VALUES(name),
          password = VALUES(password),
          phone = VALUES(phone),
          role = VALUES(role)
      `,
      [user.name, user.email, hashedPassword, user.phone, user.role]
    );
  }

  const [rows] = await pool.query(
    'SELECT id, name, email, phone, role, is_locked, created_at FROM users WHERE email IN (?, ?, ?) ORDER BY id',
    DEMO_USERS.map((user) => user.email)
  );

  console.log('Demo users seeded successfully:');
  console.table(rows);
}

seedDemoUsers()
  .catch((error) => {
    console.error('Failed to seed demo users:');
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await pool.end();
  });