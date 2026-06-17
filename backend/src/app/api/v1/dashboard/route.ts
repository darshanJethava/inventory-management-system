import { type NextRequest } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { Product } from "@/lib/database/models/Product";
import { Sale } from "@/lib/database/models/Sale";
import { successJson } from "@/lib/utils/apiResponse";
import { ROLES } from "@/lib/constants/roles";
import mongoose from "mongoose";

export const GET = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.STAFF);

  const businessId = user.businessId;
  const businessObjectId = new mongoose.Types.ObjectId(businessId.toString());

  // Date ranges
  const todayStart = new Date();
  todayStart.setHours(0, 0, 0, 0);
  const todayEnd = new Date();
  todayEnd.setHours(23, 59, 59, 999);

  const monthStart = new Date();
  monthStart.setDate(1);
  monthStart.setHours(0, 0, 0, 0);

  const [
    totalProducts,
    lowStockCount,
    totalStockResult,
    todaySalesResult,
    monthSalesResult,
    recentSales,
  ] = await Promise.all([
    // Total active products
    Product.countDocuments({ businessId, isActive: true }),

    // Low stock count
    Product.countDocuments({
      businessId,
      isActive: true,
      $expr: { $lte: ["$quantity", "$lowStockAlert"] },
    }),

    // Total stock units across all products
    Product.aggregate([
      { $match: { businessId: businessObjectId, isActive: true } },
      { 
        $group: { 
          _id: null, 
          totalStock: { $sum: "$quantity" },
          inventoryValue: { $sum: { $multiply: ["$quantity", "$costPrice"] } }
        } 
      },
    ]),

    // Today's sales total
    Sale.aggregate([
      {
        $match: {
          businessId: businessObjectId,
          status: "completed",
          createdAt: { $gte: todayStart, $lte: todayEnd },
        },
      },
      { $group: { _id: null, total: { $sum: "$total" }, count: { $sum: 1 } } },
    ]),

    // This month's sales total
    Sale.aggregate([
      {
        $match: {
          businessId: businessObjectId,
          status: "completed",
          createdAt: { $gte: monthStart },
        },
      },
      { $group: { _id: null, total: { $sum: "$total" }, count: { $sum: 1 } } },
    ]),

    // Recent 5 sales
    Sale.find({ businessId, status: "completed" })
      .sort({ createdAt: -1 })
      .limit(5)
      .lean(),
  ]);

  const totalStock = totalStockResult[0]?.totalStock ?? 0;
  const inventoryValue = totalStockResult[0]?.inventoryValue ?? 0;
  const todaysSalesTotal = todaySalesResult[0]?.total ?? 0;
  const todaysSalesCount = todaySalesResult[0]?.count ?? 0;
  const monthlyRevenue = monthSalesResult[0]?.total ?? 0;
  const monthlySalesCount = monthSalesResult[0]?.count ?? 0;

  // Since we don't store historical cost price in sales yet, 
  // we'll estimate monthly profit as 30% of revenue for demonstration if it's not strictly calculated
  // Alternatively, we could just return inventoryValue
  const monthlyProfit = monthlyRevenue * 0.3;

  return successJson({
    overview: {
      totalProducts,
      totalStock,
      inventoryValue,
      lowStockCount,
      todaysSalesTotal,
      todaysSalesCount,
      monthlyRevenue,
      monthlySalesCount,
      monthlyProfit,
    },
    recentSales: recentSales.map((s: any) => ({
      id: s._id,
      receiptNumber: s.receiptNumber,
      total: s.total,
      paymentMethod: s.paymentMethod,
      itemCount: s.items?.length ?? 0,
      createdAt: s.createdAt,
    })),
  });
});
