const crypto      = require('crypto');
const Razorpay    = require('razorpay');
const User        = require('../models/User');
const Transaction = require('../models/Transaction');

// ── Razorpay instance ─────────────────────────────────────────
const razorpay = new Razorpay({
  key_id:     process.env.RAZORPAY_KEY_ID,
  key_secret: process.env.RAZORPAY_KEY_SECRET,
});

// ─────────────────────────────────────────────────────────────────
// @route   POST /api/payment/create-order
// @desc    Create a Razorpay order before payment
// @access  Private
// ─────────────────────────────────────────────────────────────────
const createOrder = async (req, res) => {
  try {
    const { amount } = req.body; // amount in ₹

    if (!amount || amount < 10) {
      return res.status(400).json({ message: 'Minimum deposit amount is ₹10' });
    }
    if (amount > 100000) {
      return res.status(400).json({ message: 'Maximum deposit amount is ₹1,00,000' });
    }

    const options = {
      amount:   Math.round(amount * 100), // Razorpay expects paise
      currency: 'INR',
      receipt:  `receipt_${req.user._id}_${Date.now()}`,
      notes: {
        userId:   req.user._id.toString(),
        username: req.user.username,
      },
    };

    const order = await razorpay.orders.create(options);

    return res.status(200).json({
      orderId:  order.id,
      amount:   order.amount,    // in paise
      currency: order.currency,
      keyId:    process.env.RAZORPAY_KEY_ID,
    });

  } catch (error) {
    console.error('Create Order Error:', error);
    return res.status(500).json({ message: 'Failed to create payment order' });
  }
};

// ─────────────────────────────────────────────────────────────────
// @route   POST /api/payment/verify
// @desc    Verify Razorpay payment signature & credit wallet
// @access  Private
// ─────────────────────────────────────────────────────────────────
const verifyPayment = async (req, res) => {
  try {
    const { razorpayOrderId, razorpayPaymentId, razorpaySignature } = req.body;

    if (!razorpayOrderId || !razorpayPaymentId || !razorpaySignature) {
      return res.status(400).json({ message: 'Missing payment verification fields' });
    }

    // ── Verify signature ───────────────────────────────────────
    const body             = `${razorpayOrderId}|${razorpayPaymentId}`;
    const expectedSignature = crypto
      .createHmac('sha256', process.env.RAZORPAY_KEY_SECRET)
      .update(body)
      .digest('hex');

    if (expectedSignature !== razorpaySignature) {
      return res.status(400).json({ message: 'Payment verification failed. Invalid signature.' });
    }

    // ── Fetch order details from Razorpay ─────────────────────
    const order  = await razorpay.orders.fetch(razorpayOrderId);
    const amountInRupees = order.amount / 100;

    // ── Credit wallet (atomic) ─────────────────────────────────
    const user = await User.findByIdAndUpdate(
      req.user._id,
      { $inc: { walletBalance: amountInRupees } },
      { new: true }
    );

    // ── Save transaction record ────────────────────────────────
    await Transaction.create({
      user:              req.user._id,
      type:              'credit',
      category:          'deposit',
      amount:            amountInRupees,
      status:            'completed',
      razorpayOrderId,
      razorpayPaymentId,
      razorpaySignature,
      description:       `Wallet top-up ₹${amountInRupees}`,
    });

    return res.status(200).json({
      message:    `₹${amountInRupees} added to your wallet! 🎉`,
      newBalance: user.walletBalance,
    });

  } catch (error) {
    console.error('Verify Payment Error:', error);
    return res.status(500).json({ message: 'Payment verification failed' });
  }
};

module.exports = { createOrder, verifyPayment };
