const { pool } = require('../config/db');

const findByEmail = async (email) => {
  const [rows] = await pool.query('SELECT * FROM users WHERE email = ? LIMIT 1', [email]);
  return rows[0] || null;
};

const findById = async (id) => {
  const [rows] = await pool.query('SELECT * FROM users WHERE id = ? LIMIT 1', [id]);
  return rows[0] || null;
};

const createUser = async ({ name, email, password, phone, role }) => {
  const [result] = await pool.query(
    'INSERT INTO users (name, email, password, phone, role) VALUES (?, ?, ?, ?, ?)',
    [name, email, password, phone || null, role || 'nguoi_thue']
  );

  return {
    id: result.insertId,
    name,
    email,
    phone: phone || null,
    role: role || 'nguoi_thue',
  };
};

const getAllUsers = async () => {
  const [rows] = await pool.query(
    'SELECT id, name, email, phone, role, is_locked, created_at FROM users ORDER BY id DESC'
  );

  return rows;
};

const updateLockStatus = async (id, isLocked) => {
  const [result] = await pool.query(
    'UPDATE users SET is_locked = ? WHERE id = ?',
    [isLocked ? 1 : 0, id]
  );

  return result.affectedRows > 0;
};

const updatePassword = async (id, password) => {
  const [result] = await pool.query('UPDATE users SET password = ? WHERE id = ?', [password, id]);
  return result.affectedRows > 0;
};

module.exports = {
  findByEmail,
  findById,
  createUser,
  getAllUsers,
  updateLockStatus,
  updatePassword,
};