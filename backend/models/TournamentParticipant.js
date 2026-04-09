const mongoose = require('mongoose');

const tournamentParticipantSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      unique: true, 
    },
    username: String,
    avatar: String,
    status: {
      type: String,
      enum: ['in_lobby', 'reading', 'finished'],
      default: 'in_lobby',
    },
    // Time taken or score could be tracked here when they finish
    timeTaken: { type: Number, default: 0 },
  },
  { timestamps: true }
);

module.exports = mongoose.model('TournamentParticipant', tournamentParticipantSchema);
