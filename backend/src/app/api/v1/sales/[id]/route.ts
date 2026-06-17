import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { Sale } from "@/lib/database/models/Sale";
import { successJson } from "@/lib/utils/apiResponse";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";

type Context = { params: Promise<{ id: string }> };

// GET /api/v1/sales/[id]
export const GET = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { id } = await params;

  const sale = await Sale.findOne({
    _id: id,
    businessId: user.businessId,
  })
    .populate("cashierId", "firstName lastName role email phone")
    .lean();

  if (!sale) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Sale not found");
  }

  return successJson(sale);
});
