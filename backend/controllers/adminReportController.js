const User = require('../models/User');
const Transaction = require('../models/Transaction');
const LearningModule = require('../models/LearningModule');
const SubModule = require('../models/SubModule');
const { ensureLearningSeed } = require('../utils/seedLearningData');

const getOverview = async (req, res) => {
  try {
    await ensureLearningSeed();

    const [userCount, activeModules, subModuleCount, totalTokens, lowTokenUsers] =
      await Promise.all([
        User.countDocuments(),
        LearningModule.countDocuments({ isActive: true }),
        SubModule.countDocuments(),
        User.aggregate([{ $group: { _id: null, total: { $sum: '$coins' } } }]),
        User.countDocuments({ coins: { $lt: 100 } }),
      ]);

    return res.status(200).json({
      stats: [
        { label: 'Total Users', value: String(userCount), note: `${lowTokenUsers} users below 100 tokens` },
        { label: 'Active Modules', value: String(activeModules), note: 'Learning Zone ready' },
        { label: 'Sub Modules', value: String(subModuleCount), note: 'Structured by lesson type' },
        { label: 'Token Pool', value: String(totalTokens[0]?.total || 0), note: 'Current tokens in user accounts' },
      ],
      activities: [
        'Learning modules seeded and connected',
        'Sub-module structure is now managed separately',
        'Reports are generated from real MongoDB data',
        'Dashboard sections are connected to dedicated APIs',
      ],
    });
  } catch (error) {
    console.error('Admin Overview Error:', error);
    return res.status(500).json({ message: 'Failed to load admin overview.' });
  }
};

const getReports = async (req, res) => {
  try {
    await ensureLearningSeed();

    const [lowTokenUsers, activeUsers, modulesCount, subModulesCount, completedTransactions] =
      await Promise.all([
        User.countDocuments({ coins: { $lt: 100 } }),
        User.countDocuments({ isOnline: true }),
        LearningModule.countDocuments(),
        SubModule.countDocuments(),
        Transaction.countDocuments({ status: 'completed' }),
      ]);

    return res.status(200).json({
      insights: [
        `Users below 100 tokens: ${lowTokenUsers}`,
        `Currently online users: ${activeUsers}`,
        `Learning modules configured: ${modulesCount}`,
        `Sub modules configured: ${subModulesCount}`,
        `Completed transactions recorded: ${completedTransactions}`,
      ],
      recommendation: {
        title: 'Sentence Reading',
        message:
          'Keep this module prominent because it bridges word practice and competitive speaking, making it the strongest pre-game learning path.',
      },
    });
  } catch (error) {
    console.error('Admin Reports Error:', error);
    return res.status(500).json({ message: 'Failed to load reports.' });
  }
};

const getSettings = async (req, res) => {
  try {
    return res.status(200).json({
      tokenPerRupee: parseInt(process.env.TOKEN_PER_RUPEE || '5', 10),
      lowTokenThreshold: 100,
      minWithdrawalAmount: parseInt(process.env.MIN_WITHDRAWAL_AMOUNT || '100', 10),
      payuBaseUrl: process.env.PAYU_BASE_URL || '',
    });
  } catch (error) {
    console.error('Admin Settings Error:', error);
    return res.status(500).json({ message: 'Failed to load settings.' });
  }
};

module.exports = {
  getOverview,
  getReports,
  getSettings,
};
