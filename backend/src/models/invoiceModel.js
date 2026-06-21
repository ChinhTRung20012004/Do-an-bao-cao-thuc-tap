const { pool } = require('../config/db');

const getInvoicesByOwner = async (ownerId) => {
  const [rows] = await pool.query(
    `SELECT
      i.id,
      i.room_id,
      i.tenant_id,
      i.amount,
      i.month,
      i.status,
      i.created_at,
      r.name AS room_name,
      u.name AS tenant_name
    FROM invoices i
    INNER JOIN rooms r ON r.id = i.room_id
    INNER JOIN tenants t ON t.id = i.tenant_id
    INNER JOIN users u ON u.id = t.user_id
    WHERE r.owner_id = ?
    ORDER BY i.id DESC`,
    [ownerId]
  );

  return rows;
};

const createInvoice = async ({ roomId, tenantId, amount, month, status }) => {
  const [result] = await pool.query(
    'INSERT INTO invoices (room_id, tenant_id, amount, month, status) VALUES (?, ?, ?, ?, ?)',
    [roomId, tenantId, amount, month, status || 'chua_thu']
  );

  return {
    id: result.insertId,
    room_id: roomId,
    tenant_id: tenantId,
    amount,
    month,
    status: status || 'chua_thu',
  };
};

const markPaid = async (id, ownerId) => {
  const [result] = await pool.query(
    `UPDATE invoices i
     INNER JOIN rooms r ON r.id = i.room_id
     SET i.status = 'da_thu'
     WHERE i.id = ? AND r.owner_id = ?`,
    [id, ownerId]
  );

  return result.affectedRows > 0;
};

const findInvoiceByIdAndOwner = async (id, ownerId) => {
  const [rows] = await pool.query(
    `SELECT
      i.id,
      i.room_id,
      i.tenant_id,
      i.amount,
      i.month,
      i.status,
      i.created_at
    FROM invoices i
    INNER JOIN rooms r ON r.id = i.room_id
    WHERE i.id = ? AND r.owner_id = ? LIMIT 1`,
    [id, ownerId]
  );

  return rows[0] || null;
};

module.exports = {
  getInvoicesByOwner,
  createInvoice,
  markPaid,
  findInvoiceByIdAndOwner,
};