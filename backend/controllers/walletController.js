const User        = require('../models/User');
const Transaction = require('../models/Transaction');

const MIN_WITHDRAWAL = parseInt(process.env.MIN_WITHDRAWAL_AMOUNT) || 100;

// ─────────────────────────────────────────────────────────────────
// @route   GET /api/wallet/balance
// @desc    Get user's wallet balance & summary
// @access  Private
// ─────────────────────────────────────────────────────────────────
const getBalance = async (req, res) => {
  try {
    const user = await User.findById(req.user._id);

    // Calculate totals from transactions
    const [deposits, withdrawals] = await Promise.all([
      Transaction.aggregate([
        { $match: { user: req.user._id, type: 'credit', status: 'completed' } },
        { $group: { _id: null, total: { $sum: '$amount' } } },
      ]),
      Transaction.aggregate([
        { $match: { user: req.user._id, type: 'debit', status: 'completed' } },
        { $group: { _id: null, total: { $sum: '$amount' } } },
      ]),
    ]);

    return res.status(200).json({
      balance:          user.walletBalance,
      tokenBalance:     user.coins,
      totalDeposited:   deposits[0]?.total   || 0,
      totalWithdrawn:   withdrawals[0]?.total || 0,
      minWithdrawal:    MIN_WITHDRAWAL,
    });
  } catch (error) {
    console.error('Get Balance Error:', error);
    return res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────────────────────────────
// @route   GET /api/wallet/transactions
// @desc    Get user's transaction history
// @access  Private
// ─────────────────────────────────────────────────────────────────
const getTransactions = async (req, res) => {
  try {
    const page  = parseInt(req.query.page)  || 1;
    const limit = parseInt(req.query.limit) || 20;
    const skip  = (page - 1) * limit;

    const [transactions, total] = await Promise.all([
      Transaction.find({ user: req.user._id })
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean(),
      Transaction.countDocuments({ user: req.user._id }),
    ]);

    return res.status(200).json({
      transactions,
      total,
      page,
      totalPages: Math.ceil(total / limit),
    });
  } catch (error) {
    console.error('Get Transactions Error:', error);
    return res.status(500).json({ message: 'Server error' });
  }
};

// ─────────────────────────────────────────────────────────────────
// @route   POST /api/wallet/withdraw
// @desc    Request a wallet withdrawal
// @access  Private
// ─────────────────────────────────────────────────────────────────
const withdraw = async (req, res) => {
  try {
    const { amount, upiId } = req.body;

    // ── Validate amount ────────────────────────────────────────
    if (!amount || isNaN(amount)) {
      return res.status(400).json({ message: 'Invalid withdrawal amount' });
    }
    if (amount < MIN_WITHDRAWAL) {
      return res.status(400).json({
        message: `Minimum withdrawal amount is ₹${MIN_WITHDRAWAL}`,
      });
    }
    if (!upiId || upiId.trim().length < 5) {
      return res.status(400).json({ message: 'Please provide a valid UPI ID' });
    }

    // ── Check wallet balance ───────────────────────────────────
    const user = await User.findById(req.user._id);
    if (user.walletBalance < amount) {
      return res.status(400).json({
        message: `Insufficient balance. Your balance is ₹${user.walletBalance}`,
      });
    }

    // ── Deduct balance (atomic) ────────────────────────────────
    const updatedUser = await User.findByIdAndUpdate(
      req.user._id,
      { $inc: { walletBalance: -amount } },
      { new: true }
    );

    // ── Save pending transaction ───────────────────────────────
    const transaction = await Transaction.create({
      user:        req.user._id,
      type:        'debit',
      category:    'withdrawal',
      amount,
      status:      'pending', // Admin will process and mark completed
      upiId:       upiId.trim(),
      description: `Withdrawal request ₹${amount} to ${upiId.trim()}`,
    });

    return res.status(200).json({
      message:    `Withdrawal request of ₹${amount} submitted! You'll receive it within 24 hours.`,
      newBalance: updatedUser.walletBalance,
      transactionId: transaction._id,
    });

  } catch (error) {
    console.error('Withdraw Error:', error);
    return res.status(500).json({ message: 'Server error' });
  }
};

module.exports = { getBalance, getTransactions, withdraw };
