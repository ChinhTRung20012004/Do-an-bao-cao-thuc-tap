const express = require('express');
const auth = require('../middlewares/auth');
const { getInvoices, createInvoice, payInvoice } = require('../controllers/invoiceController');

const router = express.Router();

router.use(auth);

router.get('/', getInvoices);
router.post('/', createInvoice);
router.put('/:id/pay', payInvoice);

module.exports = router;