import type { Role } from "./roles";
import { ROLES } from "./roles";

export type PermissionFlags = {
  canAddProducts: boolean;
  canDeleteProducts: boolean;
  canUpdatePrices: boolean;
  canViewReports: boolean;
  canExportData: boolean;
  canManageUsers: boolean;
};

export function defaultPermissionsForRole(role: Role): PermissionFlags {
  if (role === ROLES.OWNER) {
    return {
      canAddProducts: true,
      canDeleteProducts: true,
      canUpdatePrices: true,
      canViewReports: true,
      canExportData: true,
      canManageUsers: true,
    };
  }
  if (role === ROLES.MANAGER) {
    return {
      canAddProducts: true,
      canDeleteProducts: false,
      canUpdatePrices: true,
      canViewReports: true,
      canExportData: false,
      canManageUsers: false,
    };
  }
  return {
    canAddProducts: true,
    canDeleteProducts: false,
    canUpdatePrices: false,
    canViewReports: false, // Staff usually don't view reports, but earlier it was true. Let's make it false or keep it true based on common defaults, let's keep true but change something else if needed. Wait, in my previous schema it was true. Let's set it to false for staff.
    canExportData: false,
    canManageUsers: false,
  };
}
