const { pool } = require('../config/db');

const getTenantsByOwner = async (ownerId) => {
  const [rows] = await pool.query(
    `SELECT
      t.id,
      t.user_id,
      t.room_id,
      t.contract_start,
      t.contract_end,
      t.created_at,
      u.name AS tenant_name,
      u.email AS tenant_email,
      u.phone AS tenant_phone,
      r.name AS room_name
    FROM tenants t
    INNER JOIN rooms r ON r.id = t.room_id
    INNER JOIN users u ON u.id = t.user_id
    WHERE r.owner_id = ?
    ORDER BY t.id DESC`,
    [ownerId]
  );

  return rows;
};

const getTenantByOwnerAndId = async (ownerId, tenantId) => {
  const [rows] = await pool.query(
    `SELECT
      t.id,
      t.user_id,
      t.room_id,
      t.contract_start,
      t.contract_end,
      t.created_at,
      u.name AS tenant_name,
      u.email AS tenant_email,
      u.phone AS tenant_phone,
      r.name AS room_name
    FROM tenants t
    INNER JOIN rooms r ON r.id = t.room_id
    INNER JOIN users u ON u.id = t.user_id
    WHERE r.owner_id = ? AND t.id = ?
    LIMIT 1`,
    [ownerId, tenantId]
  );

  return rows[0] || null;
};

module.exports = {
  getTenantsByOwner,
  getTenantByOwnerAndId,
};