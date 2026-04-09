const express = require('express');
const router = express.Router();
const { getLeaderboard } = require('../controllers/userController');
const { protect } = require('../middleware/authMiddleware');

// @route   GET /api/users/leaderboard
// @desc    Get top players sorted by wins
// @access  Private
router.get('/leaderboard', protect, getLeaderboard);

module.exports = router;
