const mongoose = require('mongoose');

const playerSubSchema = new mongoose.Schema({
  user: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  username: String,
  avatar: String,
  status: { type: String, enum: ['waiting', 'ready', 'reading', 'finished'], default: 'waiting' },
  score: { type: Number, default: 0 },
  timeTaken: { type: Number, default: 0 },
}, { _id: false });

const multiplayerMatchSchema = new mongoose.Schema(
  {
    players: {
      type: [playerSubSchema],
      validate: [arrayLimit, '{PATH} exceeds the limit of 4'],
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

function arrayLimit(val) {
  return val.length <= 4;
}

module.exports = mongoose.model('MultiplayerMatch', multiplayerMatchSchema);
