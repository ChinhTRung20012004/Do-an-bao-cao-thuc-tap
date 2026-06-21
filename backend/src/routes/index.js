const express = require('express');
const healthRoutes = require('./healthRoutes');
const roomRoutes = require('./roomRoutes');
const authRoutes = require('./authRoutes');
const tenantRoutes = require('./tenantRoutes');
const invoiceRoutes = require('./invoiceRoutes');
const tenantSelfRoutes = require('./tenantSelfRoutes');
const adminRoutes = require('./adminRoutes');

const router = express.Router();

router.use('/api', healthRoutes);
router.use('/api/auth', authRoutes);
router.use('/api/rooms', roomRoutes);
router.use('/api/tenants', tenantRoutes);
router.use('/api/invoices', invoiceRoutes);
router.use('/api/tenant', tenantSelfRoutes);
router.use('/api/admin', adminRoutes);

module.exports = router;
