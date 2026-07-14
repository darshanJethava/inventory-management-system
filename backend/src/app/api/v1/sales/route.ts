import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { Sale } from "@/lib/database/models/Sale";
import { Product } from "@/lib/database/models/Product";
import { InventoryMovement } from "@/lib/database/models/InventoryMovement";
import { Customer } from "@/lib/database/models/Customer";
import { successJson } from "@/lib/utils/apiResponse";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import { z } from "zod";
import mongoose from "mongoose";

const customerSchema = z.object({
  name: z.string().min(1),
  phone: z.string().optional(),
  address: z.string().optional(),
  notes: z.string().optional(),
}).optional();

const createSaleSchema = z.object({
  items: z.array(
    z.object({
      productId: z.string(),
      quantity: z.coerce.number().int().min(1),
    })
  ).min(1),
  discount: z.coerce.number().min(0).default(0),
  tax: z.coerce.number().min(0).default(0),
  paymentMethod: z.enum(['cash', 'card', 'upi', 'other']),
  customer: customerSchema,
});

// GET /api/v1/sales
export const GET = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { searchParams } = req.nextUrl;
  const page = parseInt(searchParams.get("page") || "1", 10);
  const limit = parseInt(searchParams.get("limit") || "20", 10);
  const productId = searchParams.get("productId");
  const cashierId = searchParams.get("cashierId");

  const safePage = Number.isNaN(page) || page < 1 ? 1 : page;
  const safeLimit = Number.isNaN(limit) || limit < 1 ? 20 : Math.min(limit, 100);
  const skip = (safePage - 1) * safeLimit;

  const query: Record<string, unknown> = { businessId: user.businessId };
  if (cashierId) query.cashierId = cashierId;
  if (productId) query["items.productId"] = new mongoose.Types.ObjectId(productId);

  const [sales, total] = await Promise.all([
    Sale.find(query)
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(safeLimit)
      .populate("cashierId", "firstName lastName role")
      .lean(),
    Sale.countDocuments(query),
  ]);

  return successJson({
    sales,
    pagination: {
      total,
      page: safePage,
      limit: safeLimit,
      totalPages: Math.ceil(total / safeLimit),
    },
  });
});

// POST /api/v1/sales
export const POST = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const body = await req.json();
  const data = createSaleSchema.parse(body);

  const session = await mongoose.startSession();
  let newSale;

  try {
    await session.withTransaction(async () => {
      // 1. Validate and fetch all products, check stock
      const productIds = data.items.map((i) => i.productId);
      const products = await Product.find({
        _id: { $in: productIds },
        businessId: user.businessId,
        isActive: true,
      }).session(session);

      if (products.length !== data.items.length) {
        throw new ApiError(400, ERROR_CODES.VALIDATION_ERROR, "One or more products are invalid or inactive.");
      }

      const productMap = new Map(products.map((p) => [p._id.toString(), p]));
      const saleItems = [];
      const movementDrafts = [];
      let subtotal = 0;

      for (const item of data.items) {
        const p = productMap.get(item.productId);
        if (!p) throw new ApiError(400, ERROR_CODES.VALIDATION_ERROR, "Product not found.");

        if (p.quantity < item.quantity) {
          throw new ApiError(
            400,
            ERROR_CODES.VALIDATION_ERROR,
            `Insufficient stock for product: ${p.name}. Available: ${p.quantity}`
          );
        }

        const totalPrice = p.sellingPrice * item.quantity;
        subtotal += totalPrice;

        saleItems.push({
          productId: p._id,
          name: p.name,
          quantity: item.quantity,
          unitPrice: p.sellingPrice,
          totalPrice,
        });

        const previousStock = p.quantity;
        const newStock = previousStock - item.quantity;
        p.quantity = newStock;
        await p.save({ session });

        movementDrafts.push({
          businessId: user.businessId,
          productId: p._id,
          productName: p.name,
          type: "outgoing",
          quantity: item.quantity,
          previousStock,
          newStock,
          referenceType: "sale",
          performedBy: user.userId,
        });
      }

      const total = subtotal - data.discount + data.tax;
      const receiptNumber = `REC-${Date.now()}-${Math.floor(Math.random() * 1000)}`;

      const saleData = {
        businessId: user.businessId,
        cashierId: user.userId,
        receiptNumber,
        items: saleItems,
        subtotal,
        discount: data.discount,
        tax: data.tax,
        total,
        paymentMethod: data.paymentMethod,
        status: "completed",
        ...(data.customer ? { customer: data.customer } : {}),
      };

      const createdSales = await Sale.create([saleData], { session });
      const createdSale = createdSales[0];

      if (movementDrafts.length > 0) {
        await InventoryMovement.create(
          movementDrafts.map((m) => ({ ...m, referenceId: createdSale._id })),
          { session, ordered: true }
        );
      }

      // Auto-upsert Customer record if phone or name provided
      if (data.customer?.name) {
        const customerFilter: Record<string, unknown> = { businessId: user.businessId };
        if (data.customer.phone) {
          customerFilter.phone = data.customer.phone;
        } else {
          customerFilter.name = data.customer.name;
        }

        await Customer.findOneAndUpdate(
          customerFilter,
          {
            $set: {
              name: data.customer.name,
              ...(data.customer.phone ? { phone: data.customer.phone } : {}),
              ...(data.customer.address ? { address: data.customer.address } : {}),
              lastPurchaseAt: new Date(),
            },
            $inc: { totalSpent: total, totalPurchases: 1 },
          },
          { upsert: true, session, new: true }
        );
      }

      newSale = createdSale.toObject();
    });
  } catch (err: unknown) {
    if (err instanceof ApiError) throw err;
    const message = err instanceof Error ? err.message : "Transaction failed";
    throw new ApiError(500, ERROR_CODES.INTERNAL_ERROR, message);
  } finally {
    session.endSession();
  }

  return successJson(newSale, "Sale completed successfully", 201);
});
