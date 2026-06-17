import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { Product } from "@/lib/database/models/Product";
import { InventoryMovement } from "@/lib/database/models/InventoryMovement";
import { successJson } from "@/lib/utils/apiResponse";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import { z } from "zod";
import mongoose from "mongoose";

const adjustStockSchema = z.object({
  productId: z.string().min(1, "Product ID required"),
  quantity: z.coerce.number().int().min(1, "Quantity must be at least 1"),
  type: z.enum(["incoming", "outgoing", "adjustment"], {
    errorMap: () => ({ message: "Type must be incoming, outgoing, or adjustment" }),
  }),
  reason: z.enum(["new_stock", "damaged", "correction", "return", "other"]).default("other"),
  note: z.string().optional(),
});

// POST /api/v1/inventory/adjust
// Adjusts stock for a product and logs an InventoryMovement record
export const POST = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const body = await req.json();
  const data = adjustStockSchema.parse(body);

  const session = await mongoose.startSession();
  let result;

  try {
    await session.withTransaction(async () => {
      const product = await Product.findOne({
        _id: data.productId,
        businessId: user.businessId,
        isActive: true,
      }).session(session);

      if (!product) {
        throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Product not found");
      }

      const previousStock = product.quantity;
      let newStock: number;

      if (data.type === "incoming") {
        newStock = previousStock + data.quantity;
      } else if (data.type === "outgoing") {
        if (previousStock < data.quantity) {
          throw new ApiError(
            400,
            ERROR_CODES.VALIDATION_ERROR,
            `Insufficient stock. Available: ${previousStock}`
          );
        }
        newStock = previousStock - data.quantity;
      } else {
        // adjustment — set absolute value
        newStock = data.quantity;
      }

      product.quantity = newStock;
      await product.save({ session });

      const [movement] = await InventoryMovement.create(
        [
          {
            businessId: user.businessId,
            productId: product._id,
            productName: product.name,
            type: data.type,
            quantity: data.quantity,
            previousStock,
            newStock,
            referenceType: "manual_adjustment",
            note: data.note || `${data.reason} — ${data.type}`,
            performedBy: user.userId,
          },
        ],
        { session }
      );

      result = {
        movement,
        product: {
          id: product._id,
          name: product.name,
          previousStock,
          newStock,
        },
      };
    });
  } catch (err: unknown) {
    if (err instanceof ApiError) throw err;
    const message = err instanceof Error ? err.message : "Transaction failed";
    throw new ApiError(500, ERROR_CODES.INTERNAL_ERROR, message);
  } finally {
    session.endSession();
  }

  return successJson(result, "Stock adjusted successfully");
});
