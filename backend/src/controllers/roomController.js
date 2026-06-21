const roomModel = require('../models/roomModel');

const requireLandlord = (req, res) => {
  if (!req.user || req.user.role !== 'chu_tro') {
    res.status(403).json({ message: 'Forbidden' });
    return false;
  }

  return true;
};

exports.getRooms = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const rooms = await roomModel.getRoomsByOwner(req.user.id);
    res.json({ success: true, data: rooms });
  } catch (error) {
    next(error);
  }
};

exports.createRoom = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const { name, price, status, description } = req.body;

    if (!name || price === undefined) {
      return res.status(400).json({ message: 'name and price are required' });
    }

    const room = await roomModel.createRoom({
      ownerId: req.user.id,
      name: String(name).trim(),
      price,
      status: status || 'trong',
      description,
    });

    res.status(201).json({ success: true, data: room });
  } catch (error) {
    next(error);
  }
};

exports.updateRoom = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const roomId = Number(req.params.id);
    const { name, price, status, description } = req.body;

    const room = await roomModel.updateRoom(roomId, req.user.id, {
      name: name !== undefined ? String(name).trim() : undefined,
      price,
      status,
      description,
    });

    if (!room) {
      return res.status(404).json({ message: 'Room not found' });
    }

    res.json({ success: true, data: room });
  } catch (error) {
    next(error);
  }
};

exports.deleteRoom = async (req, res, next) => {
  try {
    if (!requireLandlord(req, res)) {
      return;
    }

    const roomId = Number(req.params.id);
    const deleted = await roomModel.deleteRoom(roomId, req.user.id);

    if (!deleted) {
      return res.status(404).json({ message: 'Room not found' });
    }

    res.json({ success: true, message: 'Room deleted successfully' });
  } catch (error) {
    next(error);
  }
};
