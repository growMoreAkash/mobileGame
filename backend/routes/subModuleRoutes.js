const express = require('express');
const router = express.Router();
const {
  getSubModules,
  addSubModule,
} = require('../controllers/subModuleController');

router.get('/', getSubModules);
router.post('/:moduleId', addSubModule);

module.exports = router;
