import mongoose, { Schema, type InferSchemaType } from "mongoose";

const addressSchema = new Schema(
  {
    street: String,
    city: String,
    state: String,
    zipCode: String,
    country: String,
  },
  { _id: false }
);

const settingsSchema = new Schema(
  {
    currency: { type: String, default: "INR" },
    lowStockThreshold: { type: Number, default: 10 },
    enableBarcode: { type: Boolean, default: true },
    enableNotifications: { type: Boolean, default: true },
    reportingPeriod: {
      type: String,
      enum: ["daily", "weekly", "monthly"],
      default: "daily",
    },
  },
  { _id: false }
);

const subscriptionSchema = new Schema(
  {
    plan: { type: String, enum: ["free", "basic", "premium"], default: "free" },
    startDate: Date,
    endDate: Date,
    status: {
      type: String,
      enum: ["active", "expired", "cancelled"],
      default: "active",
    },
  },
  { _id: false }
);

const businessSchema = new Schema(
  {
    name: { type: String, required: true, trim: true },
    ownerId: { type: Schema.Types.ObjectId, ref: "User", required: true },
    businessType: { type: String, trim: true },
    address: addressSchema,
    phone: { type: String, trim: true },
    email: { type: String, trim: true, lowercase: true },
    taxId: { type: String, trim: true },
    logo: { type: String },
    settings: { type: settingsSchema, default: () => ({}) },
    subscription: { type: subscriptionSchema, default: () => ({}) },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true }
);

businessSchema.index({ ownerId: 1 });
businessSchema.index({ "subscription.status": 1 });

export type BusinessDocument = InferSchemaType<typeof businessSchema> & {
  _id: mongoose.Types.ObjectId;
};

const Business =
  (mongoose.models.Business as mongoose.Model<BusinessDocument>) ||
  mongoose.model<BusinessDocument>("Business", businessSchema);

export default Business;
