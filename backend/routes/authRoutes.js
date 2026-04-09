const express = require('express');
const router  = express.Router();

const {
  registerUser,
  loginUser,
  getMe,
  logoutUser,
} = require('../controllers/authController');

const { protect } = require('../middleware/authMiddleware');

// ── Public routes ──────────────────────────────────────────────
router.post('/register', registerUser);  // POST /api/auth/register
router.post('/login',    loginUser);     // POST /api/auth/login

// ── Protected routes (require valid JWT) ───────────────────────
router.get('/me',        protect, getMe);      // GET  /api/auth/me
router.post('/logout',   protect, logoutUser); // POST /api/auth/logout

module.exports = router;
