import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { InventoryMovement } from "@/lib/database/models/InventoryMovement";
import { successJson } from "@/lib/utils/apiResponse";

// GET /api/v1/inventory/movements
// Returns paginated inventory movement history for a business
export const GET = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { searchParams } = req.nextUrl;
  const page = parseInt(searchParams.get("page") || "1", 10);
  const limit = parseInt(searchParams.get("limit") || "30", 10);
  const productId = searchParams.get("productId");
  const type = searchParams.get("type"); // incoming | outgoing | adjustment

  const safePage = Number.isNaN(page) || page < 1 ? 1 : page;
  const safeLimit = Number.isNaN(limit) || limit < 1 ? 30 : Math.min(limit, 100);
  const skip = (safePage - 1) * safeLimit;

  const query: Record<string, unknown> = { businessId: user.businessId };
  if (productId) query.productId = productId;
  if (type && ["incoming", "outgoing", "adjustment"].includes(type)) {
    query.type = type;
  }

  const [movements, total] = await Promise.all([
    InventoryMovement.find(query)
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(safeLimit)
      .populate("performedBy", "firstName lastName role")
      .populate("productId", "name category color")
      .lean(),
    InventoryMovement.countDocuments(query),
  ]);

  return successJson({
    movements,
    pagination: {
      total,
      page: safePage,
      limit: safeLimit,
      totalPages: Math.ceil(total / safeLimit),
    },
  });
});
