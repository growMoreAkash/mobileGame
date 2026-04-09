const mongoose = require('mongoose');

const transactionSchema = new mongoose.Schema(
  {
    user: {
      type:     mongoose.Schema.Types.ObjectId,
      ref:      'User',
      required: true,
    },
    type: {
      type:     String,
      enum:     ['credit', 'debit'],
      required: true,
    },
    category: {
      type:     String,
      enum:     ['deposit', 'withdrawal', 'game_entry', 'game_win', 'refund'],
      required: true,
    },
    amount: {
      type:     Number,
      required: true,
      min:      [1, 'Amount must be at least ₹1'],
    },
    status: {
      type:    String,
      enum:    ['pending', 'completed', 'failed'],
      default: 'pending',
    },
    // Razorpay references
    razorpayOrderId:   { type: String, default: '' },
    razorpayPaymentId: { type: String, default: '' },
    razorpaySignature: { type: String, default: '' },

    // Withdrawal specific
    upiId:       { type: String, default: '' },
    description: { type: String, default: '' },
  },
  { timestamps: true }
);

// Index for fast user-specific queries
transactionSchema.index({ user: 1, createdAt: -1 });

module.exports = mongoose.model('Transaction', transactionSchema);
