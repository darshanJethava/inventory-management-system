import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { Sale } from "@/lib/database/models/Sale";
import { successJson } from "@/lib/utils/apiResponse";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";
import User from "@/lib/database/models/User";

type Context = { params: Promise<{ id: string }> };

// GET /api/v1/workers/[id]/sales
export const GET = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.MANAGER);

  const { id } = await params;

  const worker = await User.findOne({
    _id: id,
    businessId: user.businessId,
  }).select("-password");

  if (!worker) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Worker not found");
  }

  const { searchParams } = req.nextUrl;
  const page = parseInt(searchParams.get("page") || "1", 10);
  const limit = parseInt(searchParams.get("limit") || "20", 10);
  const safePage = Number.isNaN(page) || page < 1 ? 1 : page;
  const safeLimit = Number.isNaN(limit) || limit < 1 ? 20 : Math.min(limit, 100);
  const skip = (safePage - 1) * safeLimit;

  const [sales, total, stats] = await Promise.all([
    Sale.find({ cashierId: id, businessId: user.businessId })
      .sort({ createdAt: -1 })
      .skip(skip)
      .limit(safeLimit)
      .lean(),
    Sale.countDocuments({ cashierId: id, businessId: user.businessId }),
    Sale.aggregate([
      { $match: { cashierId: worker._id, businessId: worker.businessId } },
      {
        $group: {
          _id: null,
          totalRevenue: { $sum: "$total" },
          totalSales: { $sum: 1 },
          avgOrderValue: { $avg: "$total" },
        },
      },
    ]),
  ]);

  return successJson({
    worker: {
      id: worker._id,
      firstName: worker.firstName,
      lastName: worker.lastName,
      role: worker.role,
      email: worker.email,
      phone: worker.phone,
      isActive: worker.isActive,
      lastLogin: worker.lastLogin,
    },
    stats: stats[0] ?? { totalRevenue: 0, totalSales: 0, avgOrderValue: 0 },
    sales,
    pagination: {
      total,
      page: safePage,
      limit: safeLimit,
      totalPages: Math.ceil(total / safeLimit),
    },
  });
});
