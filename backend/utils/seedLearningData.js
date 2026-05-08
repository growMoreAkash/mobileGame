const LearningModule = require('../models/LearningModule');
const SubModule = require('../models/SubModule');
const { learningSeed } = require('../data/learningSeed');

const ensureLearningSeed = async () => {
  for (const item of learningSeed) {
    let module = await LearningModule.findOne({
      $or: [{ slug: item.module.slug }, { title: item.module.title }],
    });

    if (!module) {
      module = await LearningModule.create(item.module);
    } else {
      const nextValues = {
        title: module.title || item.module.title,
        slug: module.slug || item.module.slug,
        type: module.type || item.module.type,
        lessonMode: module.lessonMode || item.module.lessonMode,
        description: module.description || item.module.description,
        tokenRules:
          Array.isArray(module.tokenRules) && module.tokenRules.length > 0
            ? module.tokenRules
            : item.module.tokenRules,
        isActive: typeof module.isActive === 'boolean' ? module.isActive : true,
        order: typeof module.order === 'number' ? module.order : item.module.order,
      };

      await LearningModule.updateOne({ _id: module._id }, { $set: nextValues });
      module = await LearningModule.findById(module._id);
    }

    for (const subModule of item.subModules) {
      await SubModule.findOneAndUpdate(
        { module: module._id, title: subModule.title },
        {
          $setOnInsert: {
            ...subModule,
            module: module._id,
          },
        },
        {
          new: true,
          upsert: true,
        }
      );
    }
  }
};

module.exports = { ensureLearningSeed };
