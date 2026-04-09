const mongoose = require('mongoose');

const gameQueueSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      unique: true, // A user can only be in the queue once
    },
    username: String,
    avatar: String,
  },
  { timestamps: true }
);

module.exports = mongoose.model('GameQueue', gameQueueSchema);
