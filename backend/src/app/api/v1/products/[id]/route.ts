import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { Product } from "@/lib/database/models/Product";
import { updateProductSchema } from "@/lib/validation/productSchemas";
import { successJson } from "@/lib/utils/apiResponse";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import { ROLES } from "@/lib/constants/roles";

type Context = {
  params: Promise<{ id: string }>;
};

// GET /api/v1/products/[id]
export const GET = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { id } = await params;
  const product = await Product.findOne({
    _id: id,
    businessId: user.businessId,
    isActive: true,
  }).lean();

  if (!product) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Product not found");
  }

  return successJson(product);
});

// PUT /api/v1/products/[id]
export const PUT = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { id } = await params;
  const body = await req.json();
  const data = updateProductSchema.parse(body);
  const normalized = {
    ...data,
    barcode: data.barcode?.trim() || undefined,
    description: data.description?.trim() || undefined,
    image: data.image?.trim() || undefined,
  };

  if (normalized.barcode) {
    const existing = await Product.findOne({
      businessId: user.businessId,
      barcode: normalized.barcode,
      _id: { $ne: id },
    });
    if (existing) {
      throw new ApiError(400, ERROR_CODES.VALIDATION_ERROR, "Barcode already exists");
    }
  }

  const product = await Product.findOneAndUpdate(
    { _id: id, businessId: user.businessId, isActive: true },
    { $set: normalized },
    { new: true, runValidators: true }
  ).lean();

  if (!product) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Product not found");
  }

  return successJson(product, "Product updated successfully", 200);
});

// DELETE /api/v1/products/[id]
// Soft delete product
export const DELETE = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { id } = await params;
  
  const product = await Product.findOneAndUpdate(
    { _id: id, businessId: user.businessId },
    { $set: { isActive: false } },
    { new: true }
  );

  if (!product) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Product not found");
  }

  return successJson(null, "Product deleted successfully", 200);
});
