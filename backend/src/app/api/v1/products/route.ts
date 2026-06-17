import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { Product } from "@/lib/database/models/Product";
import { createProductSchema } from "@/lib/validation/productSchemas";
import { successJson } from "@/lib/utils/apiResponse";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import { ROLES } from "@/lib/constants/roles";

// GET /api/v1/products
// Fetch all products for the business (supports search, pagination, category filtering)
export const GET = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { searchParams } = req.nextUrl;
  const page = parseInt(searchParams.get("page") || "1", 10);
  const limit = parseInt(searchParams.get("limit") || "20", 10);
  const search = searchParams.get("search");
  const category = searchParams.get("category");
  const lowStock = searchParams.get("lowStock") === "true";
  const sortBy = searchParams.get("sortBy") || "createdAt";
  const sortOrder = (searchParams.get("sortOrder") || "desc").toLowerCase();

  const query: any = { businessId: user.businessId, isActive: true };

  if (category) {
    query.category = category;
  }

  if (search) {
    query.$text = { $search: search };
  }

  if (lowStock) {
    query.$expr = { $lte: ["$quantity", "$lowStockAlert"] };
  }

  const safePage = Number.isNaN(page) || page < 1 ? 1 : page;
  const safeLimit = Number.isNaN(limit) || limit < 1 ? 20 : limit;
  const allowedSortFields = new Set([
    "createdAt",
    "name",
    "category",
    "quantity",
    "sellingPrice",
    "costPrice",
    "lowStockAlert",
  ]);
  const sortField = allowedSortFields.has(sortBy) ? sortBy : "createdAt";
  const sortDirection = sortOrder === "asc" ? 1 : -1;
  const sort: any = search
    ? { score: { $meta: "textScore" }, [sortField]: sortDirection }
    : { [sortField]: sortDirection };

  const skip = (safePage - 1) * safeLimit;

  // Execute query and count in parallel
  const [products, total] = await Promise.all([
    Product.find(query)
      .sort(sort)
      .skip(skip)
      .limit(safeLimit)
      .lean(),
    Product.countDocuments(query),
  ]);

  return successJson({
    products,
    pagination: {
      total,
      page: safePage,
      limit: safeLimit,
      totalPages: Math.ceil(total / safeLimit),
    },
  });
});

// POST /api/v1/products
// Create a new product
export const POST = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const body = await req.json();
  const data = createProductSchema.parse(body);
  const normalized = {
    ...data,
    barcode: data.barcode?.trim() || undefined,
    description: data.description?.trim() || undefined,
    image: data.image?.trim() || undefined,
  };

  // Check if barcode already exists for this business
  if (normalized.barcode) {
    const existingProduct = await Product.findOne({
      businessId: user.businessId,
      barcode: normalized.barcode,
    });

    if (existingProduct) {
      throw new ApiError(
        400,
        ERROR_CODES.VALIDATION_ERROR,
        "A product with this barcode already exists"
      );
    }
  }

  let product;
  try {
    product = await Product.create({
      ...normalized,
      businessId: user.businessId,
    });
  } catch (err: any) {
    if (err.code === 11000 && err.keyPattern?.barcode) {
      throw new ApiError(
        400,
        ERROR_CODES.VALIDATION_ERROR,
        "A product with this barcode already exists"
      );
    }
    throw err;
  }

  return successJson(product, "Product created successfully", 201);
});
