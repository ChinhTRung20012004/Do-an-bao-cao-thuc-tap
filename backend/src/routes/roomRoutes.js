const express = require('express');
const auth = require('../middlewares/auth');
const { getRooms, createRoom, updateRoom, deleteRoom } = require('../controllers/roomController');

const router = express.Router();

router.use(auth);

router.get('/', getRooms);
router.post('/', createRoom);
router.put('/:id', updateRoom);
router.delete('/:id', deleteRoom);

module.exports = router;
