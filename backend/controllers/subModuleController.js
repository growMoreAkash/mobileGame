const LearningModule = require('../models/LearningModule');
const SubModule = require('../models/SubModule');
const { ensureLearningSeed } = require('../utils/seedLearningData');

const getSubModules = async (req, res) => {
  try {
    await ensureLearningSeed();

    const modules = await LearningModule.find({})
      .select('title order')
      .sort({ order: 1, createdAt: 1 })
      .lean();

    const moduleIds = modules.map((module) => module._id);
    const subModules = await SubModule.find({ module: { $in: moduleIds } })
      .sort({ order: 1, createdAt: 1 })
      .lean();

    const grouped = modules.map((module) => ({
      moduleId: module._id,
      module: module.title,
      items: subModules.filter(
        (subModule) => subModule.module.toString() === module._id.toString()
      ),
    }));

    return res.status(200).json(grouped);
  } catch (error) {
    console.error('Sub Modules Error:', error);
    return res.status(500).json({ message: 'Failed to load sub modules.' });
  }
};

const addSubModule = async (req, res) => {
  try {
    const { moduleId } = req.params;
    const module = await LearningModule.findById(moduleId).lean();

    if (!module) {
      return res.status(404).json({ message: 'Learning module not found.' });
    }

    const subModule = await SubModule.create({
      ...req.body,
      module: moduleId,
    });

    return res.status(201).json(subModule);
  } catch (error) {
    console.error('Add Sub Module Error:', error);
    return res.status(500).json({ message: 'Failed to add sub module.' });
  }
};

module.exports = {
  getSubModules,
  addSubModule,
};
