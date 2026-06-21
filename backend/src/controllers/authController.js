const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
require('dotenv').config();

const userModel = require('../models/userModel');

const signToken = (user) => jwt.sign(
  {
    id: user.id,
    email: user.email,
    role: user.role,
    name: user.name,
  },
  process.env.JWT_SECRET,
  { expiresIn: '7d' }
);

const register = async (req, res, next) => {
  try {
    const { name, email, password, phone, role } = req.body;

    if (!name || !email || !password) {
      return res.status(400).json({ message: 'name, email, password are required' });
    }

    if (role === 'admin') {
      return res.status(400).json({ message: 'Admin accounts cannot be created via public register' });
    }

    const normalizedEmail = String(email).trim().toLowerCase();
    const existingUser = await userModel.findByEmail(normalizedEmail);

    if (existingUser) {
      return res.status(409).json({ message: 'Email already exists' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const createdUser = await userModel.createUser({
      name: String(name).trim(),
      email: normalizedEmail,
      password: hashedPassword,
      phone,
      role,
    });

    const token = signToken(createdUser);

    return res.status(201).json({
      message: 'Register successfully',
      token,
      user: createdUser,
    });
  } catch (error) {
    next(error);
  }
};

const login = async (req, res, next) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ message: 'email and password are required' });
    }

    const normalizedEmail = String(email).trim().toLowerCase();
    const user = await userModel.findByEmail(normalizedEmail);

    if (!user) {
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    if (user.is_locked) {
      return res.status(403).json({ message: 'Account is locked' });
    }

    const isMatch = await bcrypt.compare(password, user.password);

    if (!isMatch) {
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    const token = signToken(user);

    return res.json({
      message: 'Login successfully',
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        role: user.role,
      },
    });
  } catch (error) {
    next(error);
  }
};

module.exports = {
  register,
  login,
};