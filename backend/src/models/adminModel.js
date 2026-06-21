const { pool } = require('../config/db');

const getStats = async () => {
  const [[owners]] = await pool.query("SELECT COUNT(*) AS total_owners FROM users WHERE role = 'chu_tro'");
  const [[tenants]] = await pool.query("SELECT COUNT(*) AS total_tenants FROM users WHERE role = 'nguoi_thue'");
  const [[rooms]] = await pool.query('SELECT COUNT(*) AS total_rooms FROM rooms');
  const [[transactions]] = await pool.query(
    "SELECT COUNT(*) AS total_transactions_this_month FROM invoices WHERE status = 'da_thu' AND DATE_FORMAT(created_at, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')"
  );
  const [[newAccounts]] = await pool.query(
    "SELECT COUNT(*) AS new_accounts_this_week FROM users WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)"
  );
  const [[pendingReports]] = await pool.query(
    "SELECT COUNT(*) AS pending_violation_reports FROM reports WHERE status = 'cho_xu_ly'"
  );

  return {
    total_owners: owners.total_owners,
    total_tenants: tenants.total_tenants,
    total_rooms: rooms.total_rooms,
    total_transactions_this_month: transactions.total_transactions_this_month,
    new_accounts_this_week: newAccounts.new_accounts_this_week,
    pending_violation_reports: pendingReports.pending_violation_reports,
  };
};

const getReports = async () => {
  const [rows] = await pool.query(
    `SELECT id, sender, content, status, post_title, reported_user, created_at, resolved_at
     FROM reports
     ORDER BY id DESC`
  );

  return rows;
};

const resolveReport = async (id) => {
  const [result] = await pool.query(
    "UPDATE reports SET status = 'da_xu_ly', resolved_at = NOW() WHERE id = ?",
    [id]
  );

  return result.affectedRows > 0;
};

const createNotifications = async (userIds, title, message) => {
  if (!userIds.length) {
    return 0;
  }

  const values = userIds.map((userId) => [userId, title, message]);
  const [result] = await pool.query(
    'INSERT INTO notifications (user_id, title, content) VALUES ?',
    [values]
  );

  return result.affectedRows;
};

const getTargetUserIds = async ({ targetRole, userIds }) => {
  if (Array.isArray(userIds) && userIds.length > 0) {
    const placeholders = userIds.map(() => '?').join(', ');
    const [rows] = await pool.query(`SELECT id FROM users WHERE id IN (${placeholders})`, userIds);
    return rows.map((row) => row.id);
  }

  if (targetRole) {
    const [rows] = await pool.query('SELECT id FROM users WHERE role = ?', [targetRole]);
    return rows.map((row) => row.id);
  }

  const [rows] = await pool.query("SELECT id FROM users WHERE role IN ('chu_tro', 'nguoi_thue')");
  return rows.map((row) => row.id);
};

module.exports = {
  getStats,
  getReports,
  resolveReport,
  createNotifications,
  getTargetUserIds,
};