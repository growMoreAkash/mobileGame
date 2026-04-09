const mongoose = require('mongoose');

const multiplayerQueueSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      unique: true, 
    },
    username: String,
    avatar: String,
  },
  { timestamps: true }
);

module.exports = mongoose.model('MultiplayerQueue', multiplayerQueueSchema);
