const express = require('express');
const router = express.Router();
const { 
  enterLobby,
  getLobbyState,
  postMessage,
  joinGame,
  finishGame,
  leaveLobby
} = require('../controllers/tournamentController');
const { protect } = require('../middleware/authMiddleware');

router.post('/enter-lobby', protect, enterLobby);
router.get('/state',       protect, getLobbyState);
router.post('/chat',        protect, postMessage);
router.post('/join-game',   protect, joinGame);
router.post('/finish-game', protect, finishGame);
router.post('/leave',       protect, leaveLobby);

module.exports = router;
