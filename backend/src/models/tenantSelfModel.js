const { pool } = require('../config/db');

const getCurrentRoom = async (userId) => {
  const [rows] = await pool.query(
    `SELECT
      t.id AS tenant_id,
      t.user_id,
      t.room_id,
      t.contract_start,
      t.contract_end,
      t.created_at AS tenant_created_at,
      r.name,
      r.price,
      r.status,
      r.description,
      r.created_at AS room_created_at,
      u.name AS owner_name,
      u.email AS owner_email,
      u.phone AS owner_phone
    FROM tenants t
    INNER JOIN rooms r ON r.id = t.room_id
    INNER JOIN users u ON u.id = r.owner_id
    WHERE t.user_id = ?
    ORDER BY t.id DESC
    LIMIT 1`,
    [userId]
  );

  return rows[0] || null;
};

const getCurrentContract = async (userId) => getCurrentRoom(userId);

const getProfile = async (userId) => {
  const [rows] = await pool.query(
    `SELECT id, name, email, phone, role, created_at
     FROM users
     WHERE id = ?
     LIMIT 1`,
    [userId]
  );

  return rows[0] || null;
};

const getInvoicesByTenant = async (userId) => {
  const [rows] = await pool.query(
    `SELECT
      i.id,
      i.room_id,
      i.tenant_id,
      i.amount,
      i.month,
      i.status,
      i.created_at,
      r.name AS room_name
    FROM invoices i
    INNER JOIN tenants t ON t.id = i.tenant_id
    INNER JOIN rooms r ON r.id = i.room_id
    WHERE t.user_id = ?
    ORDER BY i.id DESC`,
    [userId]
  );

  return rows;
};

const payInvoiceByTenant = async (invoiceId, userId) => {
  const [result] = await pool.query(
    `UPDATE invoices i
     INNER JOIN tenants t ON t.id = i.tenant_id
     SET i.status = 'da_thu'
     WHERE i.id = ? AND t.user_id = ?`,
    [invoiceId, userId]
  );

  return result.affectedRows > 0;
};

const getNotificationsByUser = async (userId) => {
  const [rows] = await pool.query(
    `SELECT id, user_id, title, content AS message, is_read, created_at
     FROM notifications
     WHERE user_id = ?
     ORDER BY id DESC`,
    [userId]
  );

  return rows;
};

const markNotificationAsRead = async (notificationId, userId) => {
  const [result] = await pool.query(
    'UPDATE notifications SET is_read = 1 WHERE id = ? AND user_id = ?',
    [notificationId, userId]
  );

  return result.affectedRows > 0;
};

const createSupportRequest = async (_userId, _title, _message) => true;

const changePassword = async (userId, passwordHash) => {
  const [result] = await pool.query('UPDATE users SET password = ? WHERE id = ?', [passwordHash, userId]);
  return result.affectedRows > 0;
};

module.exports = {
  getCurrentRoom,
  getCurrentContract,
  getProfile,
  getInvoicesByTenant,
  payInvoiceByTenant,
  getNotificationsByUser,
  markNotificationAsRead,
  createSupportRequest,
  changePassword,
};