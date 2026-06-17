import { z } from "zod";
import { ROLES } from "@/lib/constants/roles";

export const createWorkerSchema = z.object({
  firstName: z.string().min(1, "First name is required").trim(),
  lastName: z.string().min(1, "Last name is required").trim(),
  email: z.string().email("Invalid email address").trim().toLowerCase(),
  password: z.string().min(6, "Password must be at least 6 characters"),
  role: z.enum([ROLES.OWNER, ROLES.MANAGER, ROLES.STAFF]),
  phone: z.string().optional(),
});

export const updateWorkerSchema = z.object({
  firstName: z.string().min(1, "First name is required").trim().optional(),
  lastName: z.string().min(1, "Last name is required").trim().optional(),
  email: z.string().email("Invalid email address").trim().toLowerCase().optional(),
  role: z.enum([ROLES.OWNER, ROLES.MANAGER, ROLES.STAFF]).optional(),
  phone: z.string().optional(),
  isActive: z.boolean().optional(),
});
