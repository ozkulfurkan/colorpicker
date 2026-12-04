/**
 * Role-based permission foundation. Single-user today; the matrix is here so
 * routes/services check *permissions*, never raw roles.
 */
export type Role = "admin" | "lab_manager" | "operator" | "viewer";

export type Permission =
  | "data:read"
  | "data:write"
  | "formulation:approve"
  | "pigment:price:write"
  | "import:run"
  | "ai:use"
  | "settings:write"
  | "users:manage"
  | "audit:read";

const MATRIX: Record<Role, Permission[]> = {
  admin: [
    "data:read",
    "data:write",
    "formulation:approve",
    "pigment:price:write",
    "import:run",
    "ai:use",
    "settings:write",
    "users:manage",
    "audit:read",
  ],
  lab_manager: [
    "data:read",
    "data:write",
    "formulation:approve",
    "pigment:price:write",
    "import:run",
    "ai:use",
    "audit:read",
  ],
  operator: ["data:read", "data:write", "import:run", "ai:use"],
  viewer: ["data:read"],
};

export function can(role: string, permission: Permission): boolean {
  return (MATRIX[role as Role] ?? []).includes(permission);
}
