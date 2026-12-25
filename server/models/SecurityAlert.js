import mongoose from 'mongoose';

const securityAlertSchema = new mongoose.Schema(
  {
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    business: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Business',
    },
    type: {
      type: String,
      required: true,
      enum: [
        'UNREALISTIC_PRICE',
        'DUPLICATE_PRODUCT',
        'BULK_SPAM',
        'FAILED_LOGIN_SPIKE',
        'UNUSUAL_TRANSACTION',
      ],
      index: true,
    },
    severity: {
      type: String,
      enum: ['low', 'medium', 'high'],
      default: 'medium',
      index: true,
    },
    title: {
      type: String,
      required: true,
      trim: true,
    },
    details: {
      type: mongoose.Schema.Types.Mixed,
      default: {},
    },
    status: {
      type: String,
      enum: ['open', 'reviewed', 'dismissed'],
      default: 'open',
      index: true,
    },
  },
  {
    timestamps: true,
  }
);

securityAlertSchema.index({ status: 1, createdAt: -1 });
securityAlertSchema.index({ user: 1, type: 1, createdAt: -1 });

const SecurityAlert = mongoose.model('SecurityAlert', securityAlertSchema);
export default SecurityAlert;
