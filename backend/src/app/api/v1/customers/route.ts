import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { Customer } from "@/lib/database/models/Customer";
import { successJson } from "@/lib/utils/apiResponse";

// GET /api/v1/customers
export const GET = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { searchParams } = req.nextUrl;
  const page = parseInt(searchParams.get("page") || "1", 10);
  const limit = parseInt(searchParams.get("limit") || "20", 10);
  const search = searchParams.get("search");

  const safePage = Number.isNaN(page) || page < 1 ? 1 : page;
  const safeLimit = Number.isNaN(limit) || limit < 1 ? 20 : Math.min(limit, 100);
  const skip = (safePage - 1) * safeLimit;

  const query: Record<string, unknown> = { businessId: user.businessId };
  if (search) {
    query.$or = [
      { name: { $regex: search, $options: "i" } },
      { phone: { $regex: search, $options: "i" } },
    ];
  }

  const [customers, total] = await Promise.all([
    Customer.find(query)
      .sort({ lastPurchaseAt: -1, createdAt: -1 })
      .skip(skip)
      .limit(safeLimit)
      .lean(),
    Customer.countDocuments(query),
  ]);

  return successJson({
    customers,
    pagination: {
      total,
      page: safePage,
      limit: safeLimit,
      totalPages: Math.ceil(total / safeLimit),
    },
  });
});
