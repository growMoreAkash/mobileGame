const User = require('../models/User');

// ─────────────────────────────────────────────────────────────────
// @route   GET /api/users/leaderboard
// @desc    Get top players sorted by wins
// @access  Public (or Private depending on needs, we will make it Protected for now)
// ─────────────────────────────────────────────────────────────────
const getLeaderboard = async (req, res) => {
  try {
    // Fetch top 50 users sorted by wins in descending order
    const topPlayers = await User.find({})
      .sort({ wins: -1, xp: -1 }) // Secondary sort by XP if wins are tied
      .limit(50)
      .select('username avatar wins xp level') // Only send necessary fields
      .lean();

    // Map through array to add a rank field
    const leaderboard = topPlayers.map((player, index) => ({
      ...player,
      rank: index + 1,
    }));

    return res.status(200).json({
      success: true,
      leaderboard,
    });
  } catch (error) {
    console.error('Leaderboard Fetch Error:', error);
    return res.status(500).json({ message: 'Server error while fetching leaderboard' });
  }
};

module.exports = {
  getLeaderboard,
};
