const tenantModel = require('../models/tenantModel');

const requireLandlord = (req, res) => {
  if (!req.user || req.user.role !== 'chu_tro') {
    res.status(403).json({ message: 'Forbidden' });
    return false;
  }

  return true;
};

exports.getTenants = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const tenants = await tenantModel.getTenantsByOwner(req.user.id);
    res.json({ success: true, data: tenants });
  } catch (error) {
    next(error);
  }
};

exports.getTenantById = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const tenantId = Number.parseInt(req.params.id, 10);
    if (Number.isNaN(tenantId)) {
      return res.status(400).json({ message: 'Invalid tenant id' });
    }

    const tenant = await tenantModel.getTenantByOwnerAndId(req.user.id, tenantId);
    if (!tenant) {
      return res.status(404).json({ message: 'Tenant not found' });
    }

    res.json({ success: true, data: tenant });
  } catch (error) {
    next(error);
  }
};