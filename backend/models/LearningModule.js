const mongoose = require('mongoose');

const learningModuleSchema = new mongoose.Schema(
  {
    title: { type: String, required: true, unique: true, trim: true },
    slug: { type: String, required: true, unique: true, trim: true },
    type: { type: String, default: '', trim: true },
    lessonMode: { type: String, default: '', trim: true },
    description: { type: String, default: '', trim: true },
    tokenRules: [{ type: String, trim: true }],
    isActive: { type: Boolean, default: true },
    order: { type: Number, default: 0 },
  },
  { timestamps: true }
);

module.exports = mongoose.model('LearningModule', learningModuleSchema);
