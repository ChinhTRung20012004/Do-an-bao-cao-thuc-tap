const bcrypt = require('bcryptjs');
const tenantSelfModel = require('../models/tenantSelfModel');

const requireTenant = (req, res) => {
  if (!req.user || req.user.role !== 'nguoi_thue') {
    res.status(403).json({ message: 'Forbidden' });
    return false;
  }

  return true;
};

exports.getRoom = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const room = await tenantSelfModel.getCurrentRoom(req.user.id);

    if (!room) {
      return res.status(404).json({ message: 'No active room found' });
    }

    res.json({ success: true, data: room });
  } catch (error) {
    next(error);
  }
};

exports.getContract = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const contract = await tenantSelfModel.getCurrentContract(req.user.id);

    if (!contract) {
      return res.status(404).json({ message: 'No active contract found' });
    }

    res.json({ success: true, data: contract });
  } catch (error) {
    next(error);
  }
};

exports.getProfile = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const profile = await tenantSelfModel.getProfile(req.user.id);

    if (!profile) {
      return res.status(404).json({ message: 'Profile not found' });
    }

    res.json({ success: true, data: profile });
  } catch (error) {
    next(error);
  }
};

exports.getInvoices = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const invoices = await tenantSelfModel.getInvoicesByTenant(req.user.id);
    res.json({ success: true, data: invoices });
  } catch (error) {
    next(error);
  }
};

exports.payInvoice = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const invoiceId = Number(req.params.id);
    const updated = await tenantSelfModel.payInvoiceByTenant(invoiceId, req.user.id);

    if (!updated) {
      return res.status(404).json({ message: 'Invoice not found' });
    }

    res.json({ success: true, message: 'Invoice payment confirmed' });
  } catch (error) {
    next(error);
  }
};

exports.getNotifications = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const notifications = await tenantSelfModel.getNotificationsByUser(req.user.id);
    res.json({ success: true, data: notifications });
  } catch (error) {
    next(error);
  }
};

exports.markNotificationAsRead = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const notificationId = Number(req.params.id);
    if (Number.isNaN(notificationId)) {
      return res.status(400).json({ message: 'Invalid notification id' });
    }

    const updated = await tenantSelfModel.markNotificationAsRead(notificationId, req.user.id);
    if (!updated) {
      return res.status(404).json({ message: 'Notification not found' });
    }

    res.json({ success: true, message: 'Notification marked as read' });
  } catch (error) {
    next(error);
  }
};

exports.sendSupportRequest = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const { title, message } = req.body;
    if (!title || !message) {
      return res.status(400).json({ message: 'title and message are required' });
    }

    await tenantSelfModel.createSupportRequest(req.user.id, String(title).trim(), String(message).trim());
    res.json({ success: true, message: 'Support request sent successfully' });
  } catch (error) {
    next(error);
  }
};

exports.changePassword = async (req, res, next) => {
  try {
    if (!requireTenant(req, res)) {
      return;
    }

    const { currentPassword, newPassword } = req.body;

    if (!currentPassword || !newPassword) {
      return res.status(400).json({ message: 'currentPassword and newPassword are required' });
    }

    const { pool } = require('../config/db');
    const [rows] = await pool.query('SELECT password FROM users WHERE id = ? LIMIT 1', [req.user.id]);
    const user = rows[0];

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    const isMatch = await bcrypt.compare(currentPassword, user.password);

    if (!isMatch) {
      return res.status(400).json({ message: 'Current password is incorrect' });
    }

    const passwordHash = await bcrypt.hash(newPassword, 10);
    await tenantSelfModel.changePassword(req.user.id, passwordHash);

    res.json({ success: true, message: 'Password updated successfully' });
  } catch (error) {
    next(error);
  }
};