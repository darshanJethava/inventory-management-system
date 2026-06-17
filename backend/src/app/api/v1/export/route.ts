import { type NextRequest, NextResponse } from "next/server";
import { withApi } from "@/lib/http/withApi";
import { authenticateRequest } from "@/lib/middleware/auth";
import { requireRole } from "@/lib/middleware/requireRole";
import { Product } from "@/lib/database/models/Product";
import { Sale } from "@/lib/database/models/Sale";
import { ROLES } from "@/lib/constants/roles";

// ── Helpers ──────────────────────────────────────────────────
function escapeCSV(val: unknown): string {
  const str = val == null ? "" : String(val);
  if (str.includes(",") || str.includes('"') || str.includes("\n")) {
    return `"${str.replace(/"/g, '""')}"`;
  }
  return str;
}

function toCSV(headers: string[], rows: string[][]): string {
  const headerLine = headers.map(escapeCSV).join(",");
  const dataLines = rows.map((row) => row.map(escapeCSV).join(","));
  return [headerLine, ...dataLines].join("\n");
}

// ── GET /api/v1/export?type=products|sales ────────────────────
export const GET = withApi(async (req: NextRequest) => {
  const user = authenticateRequest(req);
  requireRole(user, ROLES.OWNER, ROLES.MANAGER);

  const { searchParams } = req.nextUrl;
  const type = searchParams.get("type") ?? "products";

  const businessId = user.businessId;
  const now = new Date();
  const dateStr = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}-${String(now.getDate()).padStart(2, "0")}`;

  if (type === "products") {
    const products = await Product.find({ businessId, isActive: true }).sort({ name: 1 }).lean();

    const headers = ["Name", "Category", "Color", "Barcode", "Cost Price", "Selling Price", "Quantity", "Low Stock Alert", "Unit Type"];
    const rows = products.map((p: any) => [
      p.name,
      p.category,
      p.color,
      p.barcode ?? "",
      p.costPrice.toFixed(2),
      p.sellingPrice.toFixed(2),
      p.quantity.toString(),
      p.lowStockAlert.toString(),
      p.unitType ?? "pcs",
    ]);

    const csv = toCSV(headers, rows);

    return new NextResponse(csv, {
      status: 200,
      headers: {
        "Content-Type": "text/csv; charset=utf-8",
        "Content-Disposition": `attachment; filename="products-${dateStr}.csv"`,
        "Cache-Control": "no-store",
      },
    });
  }

  if (type === "sales") {
    const sales = await Sale.find({ businessId, status: "completed" })
      .sort({ createdAt: -1 })
      .limit(2000)
      .lean();

    const headers = [
      "Receipt Number",
      "Date",
      "Customer Name",
      "Customer Phone",
      "Payment Method",
      "Subtotal",
      "Discount",
      "Tax",
      "Total",
      "Items Count",
    ];

    const rows = sales.map((s: any) => [
      s.receiptNumber,
      new Date(s.createdAt).toISOString().split("T")[0],
      s.customer?.name ?? "",
      s.customer?.phone ?? "",
      s.paymentMethod,
      (s.subtotal ?? s.total).toFixed(2),
      (s.discount ?? 0).toFixed(2),
      (s.tax ?? 0).toFixed(2),
      s.total.toFixed(2),
      (s.items?.length ?? 0).toString(),
    ]);

    const csv = toCSV(headers, rows);

    return new NextResponse(csv, {
      status: 200,
      headers: {
        "Content-Type": "text/csv; charset=utf-8",
        "Content-Disposition": `attachment; filename="sales-${dateStr}.csv"`,
        "Cache-Control": "no-store",
      },
    });
  }

  return new NextResponse(JSON.stringify({ success: false, error: { message: "Invalid export type. Use ?type=products or ?type=sales" } }), {
    status: 400,
    headers: { "Content-Type": "application/json" },
  });
});
