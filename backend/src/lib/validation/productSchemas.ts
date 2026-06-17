import { z } from "zod";

export const createProductSchema = z.object({
  name: z.string().min(2, "Name must be at least 2 characters").max(100),
  color: z.string().min(1, "Color is required"),
  barcode: z.string().max(50).optional(),
  category: z.string().min(2, "Category must be at least 2 characters").max(50),
  description: z.string().max(500).optional(),
  costPrice: z.coerce.number().min(0, "Cost price cannot be negative"),
  sellingPrice: z.coerce.number().min(0, "Selling price cannot be negative"),
  quantity: z.coerce
    .number()
    .int("Quantity must be a whole number")
    .min(0, "Quantity cannot be negative"),
  image: z.string().max(500).optional(),
  lowStockAlert: z.coerce.number().int().min(0, "Alert level cannot be negative"),
});

export const updateProductSchema = createProductSchema.partial();
