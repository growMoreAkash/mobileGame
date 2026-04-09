const TournamentParticipant = require('../models/TournamentParticipant');
const TournamentMessage = require('../models/TournamentMessage');

const TOURNAMENT_SENTENCE = "In the grand finale of the global championship, only the swiftest and most articulate reader will survive to claim the platinum crown.";

// @route   POST /api/tournament/enter
// @desc    Enter the tournament lobby
// @access  Private
const enterLobby = async (req, res) => {
  try {
    const userId = req.user._id;

    await TournamentParticipant.updateOne(
      { user: userId },
      { 
        $set: { 
          user: userId, 
          username: req.user.username, 
          avatar: req.user.avatar || '',
          status: 'in_lobby', // Always reset to in_lobby on entry
          timeTaken: 0
        } 
      },
      { upsert: true }
    );

    return res.status(200).json({ status: 'entered' });
  } catch (error) {
    console.error('Enter Lobby Error:', error);
    return res.status(500).json({ message: 'Error entering lobby' });
  }
};

// @route   GET /api/tournament/state
// @desc    Poll the current lobby state (chat + participants)
// @access  Private
const getLobbyState = async (req, res) => {
    try {
      // Get the last 50 messages to keep the payload reasonably small
      const messages = await TournamentMessage.find().sort({ createdAt: -1 }).limit(50);
      const participants = await TournamentParticipant.find().sort({ createdAt: 1 });
      
      return res.status(200).json({
          // Send messages back in chronological order
          messages: messages.reverse(),
          participants
      });
    } catch (error) {
      console.error('Get State Error:', error);
      return res.status(500).json({ message: 'Error getting lobby state' });
    }
};

// @route   POST /api/tournament/chat
// @desc    Send a chat message to the global lobby
// @access  Private
const postMessage = async (req, res) => {
    try {
        const { text } = req.body;
        if (!text || text.trim() === '') {
            return res.status(400).json({ message: 'Text is required' });
        }

        await TournamentMessage.create({
            user: req.user._id,
            username: req.user.username,
            avatar: req.user.avatar || '',
            text: text.trim().substring(0, 500) // basic validation limit
        });

        return res.status(200).json({ status: 'sent' });
    } catch (error) {
        console.error('Post Message Error:', error);
        return res.status(500).json({ message: 'Error posting message' });
    }
};

// @route   POST /api/tournament/join-game
// @desc    Change status to reading and fetch the sentence
// @access  Private
const joinGame = async (req, res) => {
    try {
        await TournamentParticipant.updateOne(
            { user: req.user._id },
            { $set: { status: 'reading' } }
        );
        return res.status(200).json({ sentence: TOURNAMENT_SENTENCE });
    } catch (error) {
        console.error('Join Game Error:', error);
        return res.status(500).json({ message: 'Error joining game' });
    }
};

// @route   POST /api/tournament/finish-game
// @desc    Finish reading, update status, and return to lobby theoretically
// @access  Private
const finishGame = async (req, res) => {
    try {
        const { timeTaken } = req.body;
        await TournamentParticipant.updateOne(
            { user: req.user._id },
            { $set: { status: 'finished', timeTaken: timeTaken || 0 } }
        );
        return res.status(200).json({ status: 'finished' });
    } catch (error) {
        console.error('Finish Game Error:', error);
        return res.status(500).json({ message: 'Error completing run' });
    }
}

// @route   POST /api/tournament/leave
// @desc    Completely exit the tournament
// @access  Private
const leaveLobby = async (req, res) => {
    try {
        await TournamentParticipant.deleteOne({ user: req.user._id });
        return res.status(200).json({ status: 'left' });
    } catch (error) {
        console.error('Leave Lobby Error:', error);
        return res.status(500).json({ message: 'Error leaving lobby' });
    }
}

module.exports = {
  enterLobby,
  getLobbyState,
  postMessage,
  joinGame,
  finishGame,
  leaveLobby
};
