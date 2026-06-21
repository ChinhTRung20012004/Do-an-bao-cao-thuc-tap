const express = require('express');
const auth = require('../middlewares/auth');
const {
  getRoom,
  getContract,
  getProfile,
  getInvoices,
  payInvoice,
  getNotifications,
  markNotificationAsRead,
  sendSupportRequest,
  changePassword,
} = require('../controllers/tenantSelfController');

const router = express.Router();

router.use(auth);

router.get('/room', getRoom);
router.get('/contract', getContract);
router.get('/profile', getProfile);
router.get('/invoices', getInvoices);
router.post('/invoices/:id/pay', payInvoice);
router.get('/notifications', getNotifications);
router.put('/notifications/:id/read', markNotificationAsRead);
router.post('/support', sendSupportRequest);
router.put('/password', changePassword);

module.exports = router;