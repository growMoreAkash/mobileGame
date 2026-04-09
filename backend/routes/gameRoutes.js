const express = require('express');
const router = express.Router();
const { findMatch, checkMatchStatus, cancelMatch, exitMatch } = require('../controllers/gameController');
const { protect } = require('../middleware/authMiddleware');

router.post('/find-match',   protect, findMatch);
router.get('/match-status',  protect, checkMatchStatus);
router.post('/cancel-match', protect, cancelMatch);
router.post('/exit-match',   protect, exitMatch);

module.exports = router;
