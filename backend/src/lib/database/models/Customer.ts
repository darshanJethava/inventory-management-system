import mongoose, { Document, Model, Schema } from "mongoose";

export interface ICustomer extends Document {
  businessId: mongoose.Types.ObjectId;
  name: string;
  phone?: string;
  address?: string;
  totalSpent: number;
  totalPurchases: number;
  lastPurchaseAt?: Date;
  createdAt: Date;
  updatedAt: Date;
}

const customerSchema = new Schema<ICustomer>(
  {
    businessId: { type: Schema.Types.ObjectId, ref: "Business", required: true, index: true },
    name: { type: String, required: true, trim: true },
    phone: { type: String, trim: true },
    address: { type: String, trim: true },
    totalSpent: { type: Number, default: 0, min: 0 },
    totalPurchases: { type: Number, default: 0, min: 0 },
    lastPurchaseAt: { type: Date },
  },
  {
    timestamps: true,
  }
);

// Unique customer per business per phone (if phone provided)
customerSchema.index({ businessId: 1, phone: 1 }, { unique: true, sparse: true });
customerSchema.index({ businessId: 1, name: 1 });
customerSchema.index({ name: "text", phone: "text" });

export const Customer: Model<ICustomer> =
  mongoose.models.Customer || mongoose.model<ICustomer>("Customer", customerSchema);
