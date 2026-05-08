const express = require('express');
const router = express.Router();
const { getModules } = require('../controllers/learningModuleController');

router.get('/modules', getModules);

module.exports = router;
