import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { ROLES } from "@/lib/constants/roles";
import { Customer } from "@/lib/database/models/Customer";
import { Sale } from "@/lib/database/models/Sale";
import { successJson } from "@/lib/utils/apiResponse";
import { ApiError } from "@/lib/utils/apiError";
import { ERROR_CODES } from "@/lib/constants/errorCodes";

type Context = { params: Promise<{ id: string }> };

// GET /api/v1/customers/[id]
export const GET = withApi(async (req: NextRequest, { params }: Context) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const { id } = await params;

  const customer = await Customer.findOne({
    _id: id,
    businessId: user.businessId,
  }).lean();

  if (!customer) {
    throw new ApiError(404, ERROR_CODES.NOT_FOUND, "Customer not found");
  }

  // Fetch purchase history — sales where customer.phone or customer.name matches
  const salesQuery: Record<string, unknown> = { businessId: user.businessId };
  if (customer.phone) {
    salesQuery["customer.phone"] = customer.phone;
  } else {
    salesQuery["customer.name"] = customer.name;
  }

  const purchases = await Sale.find(salesQuery)
    .sort({ createdAt: -1 })
    .limit(50)
    .populate("cashierId", "firstName lastName")
    .lean();

  return successJson({ customer, purchases });
});
