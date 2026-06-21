const express = require('express');
const auth = require('../middlewares/auth');
const { getTenants, getTenantById } = require('../controllers/tenantController');

const router = express.Router();

router.use(auth);

router.get('/', getTenants);
router.get('/:id', getTenantById);

module.exports = router;