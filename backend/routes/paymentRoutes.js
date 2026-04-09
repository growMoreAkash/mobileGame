const express = require('express');
const router  = express.Router();
const { createOrder, verifyPayment } = require('../controllers/paymentController');
const { protect } = require('../middleware/authMiddleware');

router.post('/create-order', protect, createOrder);   // POST /api/payment/create-order
router.post('/verify',       protect, verifyPayment); // POST /api/payment/verify

module.exports = router;
