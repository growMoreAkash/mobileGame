const crypto = require('crypto');
const User = require('../models/User');
const Transaction = require('../models/Transaction');

const PAYU_BASE_URL = process.env.PAYU_BASE_URL || 'https://secure.payu.in/_payment';
const PAYU_MERCHANT_KEY = process.env.PAYU_MERCHANT_KEY || '';
const PAYU_MERCHANT_SALT = process.env.PAYU_MERCHANT_SALT || '';
const PAYU_SUCCESS_URL = process.env.PAYU_SUCCESS_URL || 'http://localhost:5000/api/payment/payu/callback';
const PAYU_FAILURE_URL = process.env.PAYU_FAILURE_URL || PAYU_SUCCESS_URL;
const TOKEN_PER_RUPEE = parseInt(process.env.TOKEN_PER_RUPEE || '5', 10);

const formatAmount = (amount) => Number(amount).toFixed(2);

const sha512 = (value) =>
  crypto.createHash('sha512').update(value).digest('hex');

const buildRequestHash = ({
  txnid,
  amount,
  productinfo,
  firstname,
  email,
  udf1 = '',
  udf2 = '',
  udf3 = '',
  udf4 = '',
  udf5 = '',
}) => {
  const hashString = [
    PAYU_MERCHANT_KEY,
    txnid,
    formatAmount(amount),
    productinfo,
    firstname,
    email,
    udf1,
    udf2,
    udf3,
    udf4,
    udf5,
    '',
    '',
    '',
    '',
    '',
    PAYU_MERCHANT_SALT,
  ].join('|');

  return sha512(hashString);
};

const buildResponseHash = (payload) => {
  const reverseParts = [
    payload.additional_charges || null,
    PAYU_MERCHANT_SALT,
    payload.status || '',
    '',
    '',
    '',
    '',
    '',
    payload.udf5 || '',
    payload.udf4 || '',
    payload.udf3 || '',
    payload.udf2 || '',
    payload.udf1 || '',
    payload.email || '',
    payload.firstname || '',
    payload.productinfo || '',
    formatAmount(payload.amount || 0),
    payload.txnid || '',
    PAYU_MERCHANT_KEY,
  ].filter((part) => part !== null);

  return sha512(reverseParts.join('|'));
};

const renderCallbackPage = ({ title, message, color }) => `
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>${title}</title>
    <style>
      body {
        margin: 0;
        font-family: Arial, sans-serif;
        background: #0f172a;
        color: #e2e8f0;
        min-height: 100vh;
        display: grid;
        place-items: center;
      }
      .card {
        width: min(92vw, 420px);
        background: #111827;
        border: 1px solid rgba(148, 163, 184, 0.2);
        border-radius: 20px;
        padding: 28px;
        text-align: center;
        box-shadow: 0 20px 50px rgba(0, 0, 0, 0.35);
      }
      .dot {
        width: 18px;
        height: 18px;
        border-radius: 999px;
        background: ${color};
        margin: 0 auto 16px;
      }
      h1 { margin: 0 0 10px; font-size: 24px; }
      p { margin: 0; line-height: 1.5; color: #cbd5e1; }
    </style>
  </head>
  <body>
    <div class="card">
      <div class="dot"></div>
      <h1>${title}</h1>
      <p>${message}</p>
    </div>
  </body>
</html>
`;

const renderCheckoutPage = ({ paymentUrl, fields }) => {
  const inputs = Object.entries(fields)
    .map(
      ([key, value]) =>
        `<input type="hidden" name="${key}" value="${String(value).replace(/"/g, '&quot;')}" />`
    )
    .join('\n');

  return `
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Redirecting to PayU</title>
  </head>
  <body style="font-family: Arial, sans-serif; background: #0f172a; color: #e2e8f0; display: grid; place-items: center; min-height: 100vh; margin: 0;">
    <form id="payuForm" action="${paymentUrl}" method="post">
      ${inputs}
    </form>
    <div style="text-align:center;">
      <h1 style="margin-bottom: 10px;">Redirecting to PayU</h1>
      <p style="color:#cbd5e1;">Please wait while we open the secure payment page.</p>
    </div>
    <script>
      document.getElementById('payuForm').submit();
    </script>
  </body>
</html>
`;
};

const initiatePayuPayment = async (req, res) => {
  try {
    const { amount } = req.body;
    const parsedAmount = Number(amount);

    if (!PAYU_MERCHANT_KEY || !PAYU_MERCHANT_SALT) {
      return res.status(500).json({ message: 'PayU is not configured on the server.' });
    }

    if (!Number.isFinite(parsedAmount) || parsedAmount < 10) {
      return res.status(400).json({ message: 'Minimum deposit amount is Rs 10.' });
    }

    if (parsedAmount > 100000) {
      return res.status(400).json({ message: 'Maximum deposit amount is Rs 1,00,000.' });
    }

    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(404).json({ message: 'User not found.' });
    }

    const txnid = `TXN${Date.now()}${crypto.randomBytes(4).toString('hex')}`.slice(0, 28);
    const productinfo = 'Game wallet recharge';
    const tokenAmount = Math.round(parsedAmount * TOKEN_PER_RUPEE);

    await Transaction.create({
      user: req.user._id,
      type: 'credit',
      category: 'deposit',
      amount: parsedAmount,
      status: 'pending',
      paymentGateway: 'payu',
      gatewayTxnId: txnid,
      description: `Wallet recharge Rs ${formatAmount(parsedAmount)} for ${tokenAmount} tokens`,
      tokensCredited: tokenAmount,
    });

    return res.status(200).json({
      checkoutUrl: `${req.protocol}://${req.get('host')}/api/payment/payu/checkout/${txnid}`,
      transactionId: txnid,
      tokensToCredit: tokenAmount,
      rate: TOKEN_PER_RUPEE,
    });
  } catch (error) {
    console.error('Initiate PayU Payment Error:', error);
    return res.status(500).json({ message: 'Failed to initiate PayU payment.' });
  }
};

const renderPayuCheckout = async (req, res) => {
  try {
    const { txnId } = req.params;
    const transaction = await Transaction.findOne({
      gatewayTxnId: txnId,
      paymentGateway: 'payu',
      status: 'pending',
    }).populate('user');

    if (!transaction || !transaction.user) {
      return res.status(404).send(renderCallbackPage({
        title: 'Checkout Not Found',
        message: 'This checkout session is missing or already processed.',
        color: '#ef4444',
      }));
    }

    const paymentPayload = {
      key: PAYU_MERCHANT_KEY,
      txnid: transaction.gatewayTxnId,
      amount: formatAmount(transaction.amount),
      productinfo: 'Game wallet recharge',
      firstname: transaction.user.username,
      email: transaction.user.email,
      phone: '',
      surl: PAYU_SUCCESS_URL,
      furl: PAYU_FAILURE_URL,
      service_provider: 'payu_paisa',
      udf1: String(transaction.user._id),
      udf2: String(transaction.tokensCredited || Math.round(transaction.amount * TOKEN_PER_RUPEE)),
      udf3: '',
      udf4: '',
      udf5: '',
    };

    const hash = buildRequestHash(paymentPayload);

    return res.status(200).send(renderCheckoutPage({
      paymentUrl: PAYU_BASE_URL,
      fields: {
        ...paymentPayload,
        hash,
      },
    }));
  } catch (error) {
    console.error('Render PayU Checkout Error:', error);
    return res.status(500).send(renderCallbackPage({
      title: 'Checkout Error',
      message: 'We could not open the payment page right now.',
      color: '#ef4444',
    }));
  }
};

const handlePayuCallback = async (req, res) => {
  try {
    const payload = req.body || {};
    const {
      txnid,
      mihpayid,
      status,
      hash,
    } = payload;

    const transaction = await Transaction.findOne({ gatewayTxnId: txnid, paymentGateway: 'payu' });
    if (!transaction) {
      return res.status(404).send(renderCallbackPage({
        title: 'Transaction Not Found',
        message: 'We could not match this payment to a wallet recharge request.',
        color: '#ef4444',
      }));
    }

    const expectedHash = buildResponseHash(payload);
    if (!hash || expectedHash !== hash) {
      transaction.status = 'failed';
      transaction.gatewayStatus = status || 'tampered';
      await transaction.save();

      return res.status(400).send(renderCallbackPage({
        title: 'Payment Validation Failed',
        message: 'The payment response could not be verified. No tokens were credited.',
        color: '#ef4444',
      }));
    }

    if (transaction.status === 'completed') {
      return res.status(200).send(renderCallbackPage({
        title: 'Payment Already Processed',
        message: 'This payment was already verified earlier. Your tokens are already in your account.',
        color: '#22c55e',
      }));
    }

    transaction.gatewayPaymentId = mihpayid || '';
    transaction.gatewaySignature = hash;
    transaction.gatewayStatus = status || '';

    if (status !== 'success') {
      transaction.status = 'failed';
      await transaction.save();

      return res.status(200).send(renderCallbackPage({
        title: 'Payment Failed',
        message: 'Your payment did not complete, so no tokens were credited.',
        color: '#ef4444',
      }));
    }

    const tokens = transaction.tokensCredited || Math.round(transaction.amount * TOKEN_PER_RUPEE);

    const user = await User.findByIdAndUpdate(
      transaction.user,
      { $inc: { coins: tokens } },
      { new: true }
    );

    transaction.status = 'completed';
    transaction.description = `Wallet recharge Rs ${formatAmount(transaction.amount)} -> ${tokens} tokens`;
    await transaction.save();

    return res.status(200).send(renderCallbackPage({
      title: 'Payment Successful',
      message: `${tokens} tokens have been credited to your account. You can return to the app now.`,
      color: '#22c55e',
    }));
  } catch (error) {
    console.error('PayU Callback Error:', error);
    return res.status(500).send(renderCallbackPage({
      title: 'Server Error',
      message: 'We hit an error while processing your payment. Please contact support before retrying.',
      color: '#ef4444',
    }));
  }
};

const getPaymentStatus = async (req, res) => {
  try {
    const { txnId } = req.params;
    const transaction = await Transaction.findOne({
      user: req.user._id,
      gatewayTxnId: txnId,
      paymentGateway: 'payu',
    }).lean();

    if (!transaction) {
      return res.status(404).json({ message: 'Payment not found.' });
    }

    return res.status(200).json({
      status: transaction.status,
      amount: transaction.amount,
      tokensCredited: transaction.tokensCredited,
      gatewayStatus: transaction.gatewayStatus,
      description: transaction.description,
    });
  } catch (error) {
    console.error('Get Payment Status Error:', error);
    return res.status(500).json({ message: 'Failed to fetch payment status.' });
  }
};

module.exports = {
  initiatePayuPayment,
  renderPayuCheckout,
  handlePayuCallback,
  getPaymentStatus,
};
