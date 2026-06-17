import mongoose, { Document, Model, Schema } from "mongoose";

export interface ISaleItem {
  productId: mongoose.Types.ObjectId;
  name: string;
  quantity: number;
  unitPrice: number;
  totalPrice: number;
}

export interface ISaleCustomer {
  name: string;
  phone?: string;
  address?: string;
  notes?: string;
}

export interface ISale extends Document {
  businessId: mongoose.Types.ObjectId;
  cashierId: mongoose.Types.ObjectId;
  receiptNumber: string;
  items: ISaleItem[];
  subtotal: number;
  discount: number;
  tax: number;
  total: number;
  paymentMethod: string;
  status: string;
  customer?: ISaleCustomer;
  createdAt: Date;
  updatedAt: Date;
}

const saleItemSchema = new Schema<ISaleItem>({
  productId: { type: Schema.Types.ObjectId, ref: "Product", required: true },
  name: { type: String, required: true },
  quantity: { type: Number, required: true, min: 1 },
  unitPrice: { type: Number, required: true, min: 0 },
  totalPrice: { type: Number, required: true, min: 0 },
}, { _id: false });

const saleCustomerSchema = new Schema<ISaleCustomer>(
  {
    name: { type: String, required: true, trim: true },
    phone: { type: String, trim: true },
    address: { type: String, trim: true },
    notes: { type: String, trim: true },
  },
  { _id: false }
);

const saleSchema = new Schema<ISale>(
  {
    businessId: { type: Schema.Types.ObjectId, ref: "Business", required: true, index: true },
    cashierId: { type: Schema.Types.ObjectId, ref: "User", required: true, index: true },
    receiptNumber: { type: String, required: true, unique: true },
    items: { type: [saleItemSchema], required: true },
    subtotal: { type: Number, required: true, min: 0 },
    discount: { type: Number, default: 0, min: 0 },
    tax: { type: Number, default: 0, min: 0 },
    total: { type: Number, required: true, min: 0 },
    paymentMethod: { type: String, required: true, enum: ['cash', 'card', 'upi', 'other'] },
    status: { type: String, required: true, enum: ['completed', 'refunded'], default: 'completed' },
    customer: { type: saleCustomerSchema },
  },
  {
    timestamps: true,
  }
);

saleSchema.index({ businessId: 1, createdAt: -1 });

export const Sale: Model<ISale> =
  mongoose.models.Sale || mongoose.model<ISale>("Sale", saleSchema);
