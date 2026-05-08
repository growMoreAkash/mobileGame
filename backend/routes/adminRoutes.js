const express = require('express');
const router = express.Router();
const { getUsers, updateUser } = require('../controllers/adminUserController');
const {
  getOverview,
  getReports,
  getSettings,
} = require('../controllers/adminReportController');

router.get('/overview', getOverview);
router.get('/users', getUsers);
router.patch('/users/:id', updateUser);
router.get('/reports', getReports);
router.get('/settings', getSettings);

module.exports = router;
