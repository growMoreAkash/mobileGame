const jwt  = require('jsonwebtoken');
const User = require('../models/User');

// ── Helper: Generate JWT ───────────────────────────────────────
const generateToken = (id) => {
  return jwt.sign({ id }, process.env.JWT_SECRET, {
    expiresIn: process.env.JWT_EXPIRES_IN || '30d',
  });
};

// ── Helper: Safe user object (no password) ─────────────────────
const safeUser = (user) => ({
  id:            user._id,
  username:      user.username,
  email:         user.email,
  level:         user.level,
  xp:            user.xp,
  coins:         user.coins,
  gamesPlayed:   user.gamesPlayed,
  wins:          user.wins,
  losses:        user.losses,
  avatar:        user.avatar,
  walletBalance: user.walletBalance,
  createdAt:     user.createdAt,
});

// ─────────────────────────────────────────────────────────────────
// @route   POST /api/auth/register
// @desc    Register a new user
// @access  Public
// ─────────────────────────────────────────────────────────────────
const registerUser = async (req, res) => {
  try {
    const { username, email, password } = req.body;

    // ── Validate required fields ───────────────────────────────
    if (!username || !email || !password) {
      return res.status(400).json({ message: 'All fields are required' });
    }

    // ── Check for existing user ────────────────────────────────
    const emailExists    = await User.findOne({ email: email.toLowerCase() });
    const usernameExists = await User.findOne({ username });

    if (emailExists) {
      return res.status(409).json({ message: 'Email is already registered' });
    }
    if (usernameExists) {
      return res.status(409).json({ message: 'Username is already taken' });
    }

    // ── Create user (password hashed via pre-save hook) ────────
    const user = await User.create({ username, email, password });

    const token = generateToken(user._id);

    return res.status(201).json({
      message: 'Account created successfully! Welcome to GameZone 🎮',
      token,
      user: safeUser(user),
    });

  } catch (error) {
    console.error('Register Error:', error);

    // Handle mongoose validation errors
    if (error.name === 'ValidationError') {
      const messages = Object.values(error.errors).map((e) => e.message);
      return res.status(400).json({ message: messages[0] });
    }

    return res.status(500).json({ message: 'Server error. Please try again.' });
  }
};


const loginUser = async (req, res) => {
  try {
    const { email, password } = req.body;

    // ── Validate ───────────────────────────────────────────────
    if (!email || !password) {
      return res.status(400).json({ message: 'Email and password are required' });
    }

    // ── Find user (include password for comparison) ────────────
    const user = await User.findOne({ email: email.toLowerCase() }).select('+password');

    if (!user) {
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    // ── Compare password ───────────────────────────────────────
    const isMatch = await user.matchPassword(password);
    if (!isMatch) {
      return res.status(401).json({ message: 'Invalid email or password' });
    }

    // ── Mark user as online ────────────────────────────────────
    user.isOnline = true;
    await user.save({ validateBeforeSave: false });

    const token = generateToken(user._id);

    return res.status(200).json({
      message: `Welcome back, ${user.username}! 🎮`,
      token,
      user: safeUser(user),
    });

  } catch (error) {
    console.error('Login Error:', error);
    return res.status(500).json({ message: 'Server error. Please try again.' });
  }
};

// ─────────────────────────────────────────────────────────────────
// @route   GET /api/auth/me
// @desc    Get current logged-in user profile
// @access  Private (requires JWT)
// ─────────────────────────────────────────────────────────────────
const getMe = async (req, res) => {
  try {
    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }
    return res.status(200).json({ user: safeUser(user) });
  } catch (error) {
    console.error('GetMe Error:', error);
    return res.status(500).json({ message: 'Server error.' });
  }
};

// ─────────────────────────────────────────────────────────────────
// @route   POST /api/auth/logout
// @desc    Logout user (mark offline)
// @access  Private
// ─────────────────────────────────────────────────────────────────
const logoutUser = async (req, res) => {
  try {
    await User.findByIdAndUpdate(req.user._id, { isOnline: false });
    return res.status(200).json({ message: 'Logged out successfully' });
  } catch (error) {
    console.error('Logout Error:', error);
    return res.status(500).json({ message: 'Server error.' });
  }
};

module.exports = { registerUser, loginUser, getMe, logoutUser };
