const invoiceModel = require('../models/invoiceModel');

const requireLandlord = (req, res) => {
  if (!req.user || req.user.role !== 'chu_tro') {
    res.status(403).json({ message: 'Forbidden' });
    return false;
  }

  return true;
};

exports.getInvoices = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const invoices = await invoiceModel.getInvoicesByOwner(req.user.id);
    res.json({ success: true, data: invoices });
  } catch (error) {
    next(error);
  }
};

exports.createInvoice = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const { room_id, tenant_id, amount, month, status } = req.body;

    if (!room_id || !tenant_id || amount === undefined || !month) {
      return res.status(400).json({ message: 'room_id, tenant_id, amount and month are required' });
    }

    const invoice = await invoiceModel.createInvoice({
      roomId: room_id,
      tenantId: tenant_id,
      amount,
      month,
      status,
    });

    res.status(201).json({ success: true, data: invoice });
  } catch (error) {
    next(error);
  }
};

exports.payInvoice = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const invoiceId = Number(req.params.id);
    const updated = await invoiceModel.markPaid(invoiceId, req.user.id);

    if (!updated) {
      return res.status(404).json({ message: 'Invoice not found' });
    }

    const invoice = await invoiceModel.findInvoiceByIdAndOwner(invoiceId, req.user.id);

    res.json({
      success: true,
      message: 'Invoice marked as paid',
      data: invoice,
    });
  } catch (error) {
    next(error);
  }
};