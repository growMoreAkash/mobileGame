const User = require('../models/User');

const getUsers = async (req, res) => {
  try {
    const users = await User.find({})
      .sort({ createdAt: -1 })
      .select('username email coins walletBalance level isOnline')
      .lean();

    const mapped = users.map((user) => ({
      id: user._id,
      name: user.username,
      email: user.email,
      role: 'Player',
      tokens: user.coins || 0,
      wallet: `Rs ${user.walletBalance || 0}`,
      progress: 'Sentence Reading',
      status: user.isOnline ? 'Active' : (user.coins || 0) < 100 ? 'At Risk' : 'Inactive',
    }));

    return res.status(200).json(mapped);
  } catch (error) {
    console.error('Admin Users Error:', error);
    return res.status(500).json({ message: 'Failed to load users.' });
  }
};

const updateUser = async (req, res) => {
  try {
    const { id } = req.params;
    const { tokens, walletBalance, isOnline } = req.body;

    const update = {};
    if (typeof tokens === 'number') update.coins = tokens;
    if (typeof walletBalance === 'number') update.walletBalance = walletBalance;
    if (typeof isOnline === 'boolean') update.isOnline = isOnline;

    const user = await User.findByIdAndUpdate(id, update, {
      new: true,
      runValidators: true,
    }).select('username email coins walletBalance isOnline').lean();

    if (!user) {
      return res.status(404).json({ message: 'User not found.' });
    }

    return res.status(200).json({
      id: user._id,
      name: user.username,
      email: user.email,
      tokens: user.coins,
      walletBalance: user.walletBalance,
      isOnline: user.isOnline,
    });
  } catch (error) {
    console.error('Admin Update User Error:', error);
    return res.status(500).json({ message: 'Failed to update user.' });
  }
};

module.exports = { getUsers, updateUser };
