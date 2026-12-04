import { NextResponse, type NextRequest } from "next/server";
import { SESSION_COOKIE, verifySessionToken } from "@/server/auth/session-token";

/**
 * Optimistic auth gate for pages only. Real authorisation happens in the DAL
 * (database re-check) and in every API route handler.
 */
export async function proxy(req: NextRequest) {
  const secret = process.env.SESSION_SECRET ?? "";
  const session = await verifySessionToken(req.cookies.get(SESSION_COOKIE)?.value, secret);
  if (!session) {
    const url = req.nextUrl.clone();
    url.pathname = "/login";
    url.search = "";
    return NextResponse.redirect(url);
  }
  return NextResponse.next();
}

export const config = {
  // Everything except API routes, the login page, Next internals and static files.
  matcher: ["/((?!api/|login|_next/static|_next/image|favicon.ico|.*\\.(?:png|jpg|jpeg|svg|webp|ico)$).*)"],
};
