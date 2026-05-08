const express = require('express');
const router  = express.Router();
const {
  initiatePayuPayment,
  renderPayuCheckout,
  handlePayuCallback,
  getPaymentStatus,
} = require('../controllers/paymentController');
const { protect } = require('../middleware/authMiddleware');

router.post('/payu/initiate', protect, initiatePayuPayment);
router.get('/status/:txnId', protect, getPaymentStatus);
router.get('/payu/checkout/:txnId', renderPayuCheckout);
router.post('/payu/callback', handlePayuCallback);

module.exports = router;
