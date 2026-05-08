const LearningModule = require('../models/LearningModule');
const SubModule = require('../models/SubModule');
const { ensureLearningSeed } = require('../utils/seedLearningData');

const normalizeSlug = (value = '') =>
  value
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9\s-]/g, '')
    .replace(/\s+/g, '-')
    .replace(/-+/g, '-');

const normalizeTokenRules = (tokenRules = []) => {
  if (Array.isArray(tokenRules)) {
    return tokenRules.map((rule) => String(rule).trim()).filter(Boolean);
  }

  if (typeof tokenRules === 'string') {
    return tokenRules
      .split(/\r?\n|,/)
      .map((rule) => rule.trim())
      .filter(Boolean);
  }

  return [];
};

const buildModulePayload = (body = {}) => {
  const title = String(body.title || '').trim();
  const requestedSlug = String(body.slug || '').trim();

  return {
    title,
    slug: normalizeSlug(requestedSlug || title),
    type: String(body.type || '').trim(),
    lessonMode: String(body.lessonMode || '').trim(),
    description: String(body.description || '').trim(),
    tokenRules: normalizeTokenRules(body.tokenRules),
    isActive: body.isActive !== false,
    order: Number(body.order) || 0,
  };
};

const getModules = async (req, res) => {
  try {
    await ensureLearningSeed();

    const modules = await LearningModule.find({})
      .sort({ order: 1, createdAt: 1 })
      .lean();

    const moduleIds = modules.map((module) => module._id);
    const subModules = await SubModule.find({ module: { $in: moduleIds } })
      .sort({ order: 1, createdAt: 1 })
      .lean();

    const grouped = subModules.reduce((acc, subModule) => {
      const key = subModule.module.toString();
      if (!acc[key]) acc[key] = [];
      acc[key].push(subModule);
      return acc;
    }, {});

    const response = modules.map((module) => ({
      ...module,
      subModules: grouped[module._id.toString()] || [],
    }));

    return res.status(200).json(response);
  } catch (error) {
    console.error('Learning Modules Error:', error);
    return res.status(500).json({ message: 'Failed to load learning modules.' });
  }
};

const createModule = async (req, res) => {
  try {
    const payload = buildModulePayload(req.body);
    const module = await LearningModule.create(payload);
    return res.status(201).json(module);
  } catch (error) {
    console.error('Create Learning Module Error:', error);
    if (error.code === 11000) {
      return res
        .status(400)
        .json({ message: 'A learning module with this title or slug already exists.' });
    }

    if (error.name === 'ValidationError') {
      return res.status(400).json({ message: error.message });
    }

    return res.status(500).json({ message: 'Failed to create learning module.' });
  }
};

const updateModule = async (req, res) => {
  try {
    const { id } = req.params;
    const payload = buildModulePayload(req.body);
    const module = await LearningModule.findByIdAndUpdate(id, payload, {
      new: true,
      runValidators: true,
    }).lean();

    if (!module) {
      return res.status(404).json({ message: 'Learning module not found.' });
    }

    return res.status(200).json(module);
  } catch (error) {
    console.error('Update Learning Module Error:', error);
    if (error.code === 11000) {
      return res
        .status(400)
        .json({ message: 'A learning module with this title or slug already exists.' });
    }

    if (error.name === 'ValidationError') {
      return res.status(400).json({ message: error.message });
    }

    return res.status(500).json({ message: 'Failed to update learning module.' });
  }
};

module.exports = {
  getModules,
  createModule,
  updateModule,
};
