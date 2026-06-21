const bcrypt = require('bcryptjs');

const userModel = require('../models/userModel');
const adminModel = require('../models/adminModel');

const listUsers = async (req, res, next) => {
  try {
    const users = await userModel.getAllUsers();
    res.json({ success: true, data: users });
  } catch (error) {
    next(error);
  }
};

const listReports = async (req, res, next) => {
  try {
    const reports = await adminModel.getReports();
    res.json({ success: true, data: reports });
  } catch (error) {
    next(error);
  }
};

const lockUser = async (req, res, next) => {
  try {
    const userId = Number(req.params.id);
    const user = await userModel.findById(userId);

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    const nextLockedState = !Number(user.is_locked);
    await userModel.updateLockStatus(userId, nextLockedState);

    res.json({
      success: true,
      message: nextLockedState ? 'User locked successfully' : 'User unlocked successfully',
      data: {
        id: userId,
        is_locked: nextLockedState,
      },
    });
  } catch (error) {
    next(error);
  }
};

const resetPassword = async (req, res, next) => {
  try {
    const userId = Number(req.params.id);
    const user = await userModel.findById(userId);

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    const newPassword = req.body.newPassword || '12345678';
    const passwordHash = await bcrypt.hash(newPassword, 10);
    await userModel.updatePassword(userId, passwordHash);

    res.json({
      success: true,
      message: 'Password reset successfully',
      data: {
        id: userId,
      },
    });
  } catch (error) {
    next(error);
  }
};

const stats = async (req, res, next) => {
  try {
    const data = await adminModel.getStats();
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
};

const resolveReport = async (req, res, next) => {
  try {
    const reportId = Number(req.params.id);
    const updated = await adminModel.resolveReport(reportId);

    if (!updated) {
      return res.status(404).json({ message: 'Report not found' });
    }

    res.json({
      success: true,
      message: 'Report resolved successfully',
      data: { id: reportId, status: 'da_xu_ly' },
    });
  } catch (error) {
    next(error);
  }
};

const sendNotifications = async (req, res, next) => {
  try {
    const { title, message, targetRole, userIds } = req.body;

    if (!title || !message) {
      return res.status(400).json({ message: 'title and message are required' });
    }

    const targets = await adminModel.getTargetUserIds({ targetRole, userIds });
    const inserted = await adminModel.createNotifications(targets, String(title).trim(), String(message).trim());

    res.status(201).json({
      success: true,
      message: 'Notifications sent successfully',
      data: {
        recipients: targets.length,
        notifications_created: inserted,
      },
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  listUsers,
  listReports,
  lockUser,
  resetPassword,
  stats,
  resolveReport,
  sendNotifications,
};