import mongoose, { Document, Model, Schema } from "mongoose";

export interface IProduct extends Document {
  businessId: mongoose.Types.ObjectId;
  name: string;
  color: string;
  barcode?: string;
  category: string;
  description?: string;
  costPrice: number;
  sellingPrice: number;
  unitType?: string;
  quantity: number;
  image?: string;
  lowStockAlert: number;
  isActive: boolean;
  createdAt: Date;
  updatedAt: Date;
}

const productSchema = new Schema<IProduct>(
  {
    businessId: { type: Schema.Types.ObjectId, ref: "Business", required: true, index: true },
    name: { type: String, required: true, trim: true },
    color: { type: String, required: true, trim: true },
    barcode: { type: String, trim: true, index: true, sparse: true },
    category: { type: String, required: true, index: true },
    description: { type: String, trim: true },
    costPrice: { type: Number, required: true, min: 0 },
    sellingPrice: { type: Number, required: true, min: 0 },
    unitType: { type: String, default: "pcs" },
    quantity: { type: Number, required: true, default: 0 },
    image: { type: String },
    lowStockAlert: { type: Number, required: true, default: 5 },
    isActive: { type: Boolean, default: true },
  },
  {
    timestamps: true,
  }
);

// ensure barcode is unique per business if provided, ignoring nulls
productSchema.index(
  { businessId: 1, barcode: 1 },
  { unique: true, partialFilterExpression: { barcode: { $type: "string", $exists: true } } }
);

// Automatically migrate/sync indexes to remove stale indexes (like old sparse ones)
mongoose.connection.on("connected", () => {
  Product.syncIndexes().catch(err => console.error("Product syncIndexes error:", err));
});

// Full text search index
productSchema.index({ name: "text", category: "text", color: "text" });

export const Product: Model<IProduct> =
  mongoose.models.Product || mongoose.model<IProduct>("Product", productSchema);
