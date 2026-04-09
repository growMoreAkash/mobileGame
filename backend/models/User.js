const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const userSchema = new mongoose.Schema(
  {
    username: {
      type: String,
      required: [true, 'Username is required'],
      unique: true,
      trim: true,
      minlength: [3, 'Username must be at least 3 characters'],
      maxlength: [30, 'Username cannot exceed 30 characters'],
      match: [/^[a-zA-Z0-9_]+$/, 'Username can only contain letters, numbers and underscores'],
    },
    email: {
      type: String,
      required: [true, 'Email is required'],
      unique: true,
      lowercase: true,
      trim: true,
      match: [/^\S+@\S+\.\S+$/, 'Please enter a valid email'],
    },
    password: {
      type: String,
      required: [true, 'Password is required'],
      minlength: [6, 'Password must be at least 6 characters'],
      select: false, // Never return password in queries by default
    },

    // ── Game-specific fields (ready for later) ─────────────────
    level: { type: Number, default: 1 },
    xp:    { type: Number, default: 0 },
    coins: { type: Number, default: 0 },
    gamesPlayed: { type: Number, default: 0 },
    wins:   { type: Number, default: 0 },
    losses: { type: Number, default: 0 },
    avatar:   { type: String,  default: '' },
    isOnline: { type: Boolean, default: false },

    // ── Wallet ─────────────────────────────────────────────────
    walletBalance: { type: Number, default: 0, min: 0 },

  },
  {
    timestamps: true, // createdAt, updatedAt
  }
);

// ── Hash password before saving ────────────────────────────────
userSchema.pre('save', async function () {
  if (!this.isModified('password')) return;
  const salt = await bcrypt.genSalt(12);
  this.password = await bcrypt.hash(this.password, salt);
});

// ── Compare entered password with hashed password ──────────────
userSchema.methods.matchPassword = async function (enteredPassword) {
  return await bcrypt.compare(enteredPassword, this.password);
};

// ── Virtual: win rate ──────────────────────────────────────────
userSchema.virtual('winRate').get(function () {
  if (this.gamesPlayed === 0) return 0;
  return ((this.wins / this.gamesPlayed) * 100).toFixed(1);
});

module.exports = mongoose.model('User', userSchema);
