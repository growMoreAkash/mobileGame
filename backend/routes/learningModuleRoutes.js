const express = require('express');
const router = express.Router();
const {
  getModules,
  createModule,
  updateModule,
} = require('../controllers/learningModuleController');

router.get('/', getModules);
router.post('/', createModule);
router.patch('/:id', updateModule);

module.exports = router;
