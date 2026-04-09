const MultiplayerQueue = require('../models/MultiplayerQueue');
const MultiplayerMatch = require('../models/MultiplayerMatch');
const mongoose = require('mongoose');

const SENTENCES = [
  "Deep in the ancient forest, four brave explorers stumbled upon a glowing crystal that vibrated with forgotten magic.",
  "The spaceship tore through the galaxy, its four thrusters roaring as the crew braced for the impending asteroid field.",
  "In the center of the chaotic arena, the four gladiators locked eyes, knowing only one could claim the platinum trophy."
];

// @route   POST /api/multiplayer/find-match
// @desc    Join the 4-player queue. If 4 are found, create a match.
// @access  Private
const findMultiplayerMatch = async (req, res) => {
  try {
    const userId = req.user._id;

    // 1. Check if user is already IN a multiplayer match that hasn't finished
    const existingMatch = await MultiplayerMatch.findOne({
      'players.user': userId,
      status: { $in: ['starting', 'active'] }
    });

    if (existingMatch) {
      return res.status(200).json({ status: 'matched', match: existingMatch });
    }

    // 2. Add ourselves safely to the queue (upsert to avoid duplicates)
    await MultiplayerQueue.updateOne(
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

    // 3. Count the queue safely
    const count = await MultiplayerQueue.countDocuments();

    // The game ONLY starts when there are EXACTLY 4 people.
    if (count >= 4) {
      // Find 4 oldest (or random) queued users
      const queuedUsers = await MultiplayerQueue.find().sort({ createdAt: 1 }).limit(4);
      
      // Double check just in case concurrency shifted it
      if (queuedUsers.length === 4) {
        const userIds = queuedUsers.map(q => q.user);
        
        // Remove them from Queue simultaneously
        const delResult = await MultiplayerQueue.deleteMany({ user: { $in: userIds } });
        
        // Ensure we actually successfully deleted them (prevent race conditions)
        if (delResult.deletedCount === 4) {
          const randomSentence = SENTENCES[Math.floor(Math.random() * SENTENCES.length)];
          
          const playersArray = queuedUsers.map(q => ({
            user: q.user,
            username: q.username,
            avatar: q.avatar
          }));

          const newMatch = await MultiplayerMatch.create({
            players: playersArray,
            sentence: randomSentence,
          });

          return res.status(200).json({ status: 'matched', match: newMatch });
        }
      }
    }

    // If we're here, we are still waiting
    return res.status(200).json({ status: 'searching', currentCount: count });
  } catch (error) {
    console.error('Find Multiplayer Match Error:', error);
    return res.status(500).json({ message: 'Error in multiplayer matchmaking' });
  }
};

// @route   GET /api/multiplayer/match-status
// @desc    Poll status for the 4-player game
// @access  Private
const checkMultiplayerMatchStatus = async (req, res) => {
  try {
    const userId = req.user._id;

    // First check if an existing match sprouted
    const activeMatch = await MultiplayerMatch.findOne({
      'players.user': userId,
      status: { $in: ['starting', 'active'] }
    });

    if (activeMatch) {
      // Clean up queue just in case
      await MultiplayerQueue.deleteOne({ user: userId });
      return res.status(200).json({ status: 'matched', match: activeMatch });
    }

    // If no match yet, just return the current size of the queue so the UI can update
    const count = await MultiplayerQueue.countDocuments();
    return res.status(200).json({ status: 'searching', currentCount: count });
  } catch (error) {
    console.error('Check Multiplayer Status Error:', error);
    return res.status(500).json({ message: 'Error checking status' });
  }
};

// @route   POST /api/multiplayer/cancel-match
// @desc    Leave the 4-player queue
// @access  Private
const cancelMultiplayerMatch = async (req, res) => {
  try {
    await MultiplayerQueue.deleteOne({ user: req.user._id });
    return res.status(200).json({ status: 'cancelled' });
  } catch (error) {
    console.error('Cancel MP Match Error:', error);
    return res.status(500).json({ message: 'Error cancelling match' });
  }
};

// @route   POST /api/multiplayer/exit-match
// @desc    Mark player as finished. If all 4 finished, delete match.
// @access  Private
const exitMultiplayerMatch = async (req, res) => {
  try {
    const { matchId } = req.body;
    const userId = req.user._id;

    const match = await MultiplayerMatch.findById(matchId);
    if (!match) return res.status(404).json({ message: 'Match not found' });

    // Find the player in the array and mark as finished
    const playerIndex = match.players.findIndex(p => p.user.toString() === userId.toString());
    if (playerIndex !== -1) {
      match.players[playerIndex].status = 'finished';
    }

    // Check if ALL players are finished
    const allFinished = match.players.every(p => p.status === 'finished');

    if (allFinished) {
      await MultiplayerMatch.findByIdAndDelete(matchId);
      return res.status(200).json({ status: 'deleted' });
    } else {
      await match.save();
      return res.status(200).json({ status: 'exited' });
    }
  } catch (error) {
    console.error('Exit MP Match Error:', error);
    return res.status(500).json({ message: 'Error exiting match' });
  }
};


module.exports = {
  findMultiplayerMatch,
  checkMultiplayerMatchStatus,
  cancelMultiplayerMatch,
  exitMultiplayerMatch,
};
