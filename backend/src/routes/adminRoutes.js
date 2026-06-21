const express = require('express');
const auth = require('../middlewares/auth');
const admin = require('../middlewares/admin');
const {
  listUsers,
  listReports,
  lockUser,
  resetPassword,
  stats,
  resolveReport,
  sendNotifications,
} = require('../controllers/adminController');

const router = express.Router();

router.use(auth);
router.use(admin);

router.get('/users', listUsers);
router.get('/reports', listReports);
router.put('/users/:id/lock', lockUser);
router.put('/users/:id/reset-password', resetPassword);
router.get('/stats', stats);
router.put('/reports/:id/resolve', resolveReport);
router.post('/notifications', sendNotifications);

module.exports = router;