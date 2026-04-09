const express = require('express');
const router = express.Router();
const { 
  findMultiplayerMatch, 
  checkMultiplayerMatchStatus, 
  cancelMultiplayerMatch,
  exitMultiplayerMatch
} = require('../controllers/multiplayerController');
const { protect } = require('../middleware/authMiddleware');

router.post('/find-match',   protect, findMultiplayerMatch);
router.get('/match-status',  protect, checkMultiplayerMatchStatus);
router.post('/cancel-match', protect, cancelMultiplayerMatch);
router.post('/exit-match',   protect, exitMultiplayerMatch);

module.exports = router;
