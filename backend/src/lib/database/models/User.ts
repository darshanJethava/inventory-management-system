import mongoose, { Schema, type InferSchemaType } from "mongoose";
import { ROLES } from "@/lib/constants/roles";
const permissionsSchema = new Schema(
  {
    canAddProducts: { type: Boolean, default: true },
    canDeleteProducts: { type: Boolean, default: false },
    canUpdatePrices: { type: Boolean, default: false },
    canViewReports: { type: Boolean, default: true },
    canExportData: { type: Boolean, default: false },
    canManageUsers: { type: Boolean, default: false },
  },
  { _id: false }
);

const userSchema = new Schema(
  {
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    password: { type: String, required: true, select: false },
    firstName: { type: String, required: true, trim: true },
    lastName: { type: String, required: true, trim: true },
    role: {
      type: String,
      enum: [ROLES.OWNER, ROLES.MANAGER, ROLES.STAFF],
      required: true,
    },
    phone: { type: String, trim: true },
    isActive: { type: Boolean, default: true },
    businessId: { type: Schema.Types.ObjectId, ref: "Business", required: true },
    permissions: { type: permissionsSchema, required: true },
    profileImage: { type: String },
    lastLogin: { type: Date },
    createdBy: { type: Schema.Types.ObjectId, ref: "User" },
  },
  { timestamps: true }
);

userSchema.index({ businessId: 1, role: 1 });
userSchema.index({ isActive: 1 });

export type UserDocument = InferSchemaType<typeof userSchema> & {
  _id: mongoose.Types.ObjectId;
};

const User =
  (mongoose.models.User as mongoose.Model<UserDocument>) ||
  mongoose.model<UserDocument>("User", userSchema);

export default User;
