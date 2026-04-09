const mongoose = require('mongoose');

const matchSchema = new mongoose.Schema(
  {
    player1: {
      user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
      username: String,
      avatar: String,
      status: { type: String, enum: ['waiting', 'ready', 'reading', 'finished'], default: 'waiting' },
      score: { type: Number, default: 0 },
      timeTaken: { type: Number, default: 0 },
    },
    player2: {
      user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
      username: String,
      avatar: String,
      status: { type: String, enum: ['waiting', 'ready', 'reading', 'finished'], default: 'waiting' },
      score: { type: Number, default: 0 },
      timeTaken: { type: Number, default: 0 },
    },
    sentence: {
      type: String,
      required: true,
    },
    status: {
      type: String,
      enum: ['starting', 'active', 'completed', 'aborted'],
      default: 'starting',
    },
    winner: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    }
  },
  { timestamps: true }
);

module.exports = mongoose.model('Match', matchSchema);
