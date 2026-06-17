import mongoose, { Schema, type InferSchemaType } from "mongoose";

const activityLogSchema = new Schema(
  {
    businessId: { type: Schema.Types.ObjectId, ref: "Business", required: true },
    userId: { type: Schema.Types.ObjectId, ref: "User", required: true },
    action: { type: String, required: true }, // e.g. "PRODUCT_CREATED", "STOCK_UPDATED"
    entity: { type: String, required: true }, // e.g. "Product", "Sale", "Worker"
    entityId: { type: Schema.Types.ObjectId }, // sometimes action might not be tied to a single entity
    details: { type: Schema.Types.Mixed }, // Any additional details
  },
  { timestamps: true }
);

activityLogSchema.index({ businessId: 1, createdAt: -1 });
activityLogSchema.index({ userId: 1, createdAt: -1 });

export type ActivityLogDocument = InferSchemaType<typeof activityLogSchema> & {
  _id: mongoose.Types.ObjectId;
};

const ActivityLog =
  (mongoose.models.ActivityLog as mongoose.Model<ActivityLogDocument>) ||
  mongoose.model<ActivityLogDocument>("ActivityLog", activityLogSchema);

export default ActivityLog;
