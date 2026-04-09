const express = require('express');
const router  = express.Router();
const { getBalance, getTransactions, withdraw } = require('../controllers/walletController');
const { protect } = require('../middleware/authMiddleware');

// All routes protected
router.get('/balance',      protect, getBalance);       // GET  /api/wallet/balance
router.get('/transactions', protect, getTransactions);  // GET  /api/wallet/transactions
router.post('/withdraw',    protect, withdraw);          // POST /api/wallet/withdraw

module.exports = router;
