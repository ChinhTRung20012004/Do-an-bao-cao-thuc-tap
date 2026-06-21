const { pool } = require('../config/db');

const getRoomsByOwner = async (ownerId) => {
  const [rows] = await pool.query(
    'SELECT id, owner_id, name, price, status, description, created_at FROM rooms WHERE owner_id = ? ORDER BY id DESC',
    [ownerId]
  );

  return rows;
};

const createRoom = async ({ ownerId, name, price, status, description }) => {
  const [result] = await pool.query(
    'INSERT INTO rooms (owner_id, name, price, status, description) VALUES (?, ?, ?, ?, ?)',
    [ownerId, name, price, status, description || null]
  );

  return {
    id: result.insertId,
    owner_id: ownerId,
    name,
    price,
    status,
    description: description || null,
  };
};

const findRoomByIdAndOwner = async (id, ownerId) => {
  const [rows] = await pool.query('SELECT * FROM rooms WHERE id = ? AND owner_id = ? LIMIT 1', [id, ownerId]);
  return rows[0] || null;
};

const updateRoom = async (id, ownerId, fields) => {
  const updates = [];
  const values = [];

  Object.entries(fields).forEach(([key, value]) => {
    if (value !== undefined) {
      updates.push(`${key} = ?`);
      values.push(value);
    }
  });

  if (!updates.length) {
    return null;
  }

  values.push(id, ownerId);

  await pool.query(`UPDATE rooms SET ${updates.join(', ')} WHERE id = ? AND owner_id = ?`, values);

  return findRoomByIdAndOwner(id, ownerId);
};

const deleteRoom = async (id, ownerId) => {
  const [result] = await pool.query('DELETE FROM rooms WHERE id = ? AND owner_id = ?', [id, ownerId]);
  return result.affectedRows > 0;
};

module.exports = {
  getRoomsByOwner,
  createRoom,
  findRoomByIdAndOwner,
  updateRoom,
  deleteRoom,
};
