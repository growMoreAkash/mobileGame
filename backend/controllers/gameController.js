const GameQueue = require('../models/GameQueue');
const Match = require('../models/Match');
const User = require('../models/User');

const SENTENCES = [
  "The quick brown fox jumps over the lazy dog while the majestic eagle soars high above the clouded mountains.",
  "In the heart of the bustling city, a quiet artist paints a vibrant mural that captures the dreams of forgotten youth.",
  "When the thunderstorms violently clash overhead, the ancient lighthouse stands incredibly firm against the crashing waves.",
  "A brilliant scientist discovered a unique quantum element that bends the very fabric of time and spatial reality."
];

// @route   POST /api/game/find-match
// @desc    Join the matchmaking queue or find an opponent
// @access  Private
const findMatch = async (req, res) => {
  try {
    const userId = req.user._id;

    // 1. Check if user is already IN a match that hasn't finished
    const existingMatch = await Match.findOne({
      $or: [{ 'player1.user': userId }, { 'player2.user': userId }],
      status: { $in: ['starting', 'active'] }
    });

    if (existingMatch) {
      return res.status(200).json({ status: 'matched', match: existingMatch });
    }

    // 2. Try to find someone else in the queue immediately
    // For concurrency safety, findOneAndDelete atomically picks someone out
    const opponent = await GameQueue.findOneAndDelete({ user: { $ne: userId } });

    if (opponent) {
      // Create a match!
      const randomSentence = SENTENCES[Math.floor(Math.random() * SENTENCES.length)];
      
      const newMatch = await Match.create({
        player1: {
          user: opponent.user,
          username: opponent.username,
          avatar: opponent.avatar,
        },
        player2: {
          user: req.user._id,
          username: req.user.username,
          avatar: req.user.avatar,
        },
        sentence: randomSentence,
      });

      return res.status(200).json({ status: 'matched', match: newMatch });
    } else {
      // Place ourselves in the queue if we aren't already there
      await GameQueue.updateOne(
        { user: userId },
        { 
          $set: { 
            user: userId, 
            username: req.user.username, 
            avatar: req.user.avatar || '' 
          } 
        },
        { upsert: true }
      );

      return res.status(200).json({ status: 'searching' });
    }
  } catch (error) {
    console.error('Find Match Error:', error);
    return res.status(500).json({ message: 'Error matchmaking' });
  }
};

// @route   GET /api/game/match-status
// @desc    Check if a match has been found (polled by client)
// @access  Private
const checkMatchStatus = async (req, res) => {
  try {
    const userId = req.user._id;

    const activeMatch = await Match.findOne({
      $or: [{ 'player1.user': userId }, { 'player2.user': userId }],
      status: { $in: ['starting', 'active'] }
    });

    if (activeMatch) {
      // If a match is found, auto-remove them from Queue just in case
      await GameQueue.deleteOne({ user: userId });
      return res.status(200).json({ status: 'matched', match: activeMatch });
    }

    return res.status(200).json({ status: 'searching' });
  } catch (error) {
    console.error('Check Status Error:', error);
    return res.status(500).json({ message: 'Error checking status' });
  }
};

// @route   POST /api/game/cancel-match
// @desc    Leave the matchmaking queue
// @access  Private
const cancelMatch = async (req, res) => {
  try {
    await GameQueue.deleteOne({ user: req.user._id });
    return res.status(200).json({ status: 'cancelled' });
  } catch (error) {
    console.error('Cancel Match Error:', error);
    return res.status(500).json({ message: 'Error cancelling match' });
  }
};

// @route   POST /api/game/exit-match
// @desc    Mark a user as exited. If both exited, delete the match.
// @access  Private
const exitMatch = async (req, res) => {
  try {
    const { matchId } = req.body;
    const userId = req.user._id;

    const match = await Match.findById(matchId);
    if (!match) return res.status(404).json({ message: 'Match not found' });

    if (match.player1.user.toString() === userId.toString()) {
      match.player1.status = 'finished';
    } else if (match.player2.user.toString() === userId.toString()) {
      match.player2.status = 'finished';
    }

    if (match.player1.status === 'finished' && match.player2.status === 'finished') {
      await Match.findByIdAndDelete(matchId);
      return res.status(200).json({ status: 'deleted' });
    } else {
      await match.save();
      return res.status(200).json({ status: 'exited' });
    }
  } catch (error) {
    console.error('Exit Match Error:', error);
    return res.status(500).json({ message: 'Error exiting match' });
  }
};

module.exports = {
  findMatch,
  checkMatchStatus,
  cancelMatch,
  exitMatch,
};
