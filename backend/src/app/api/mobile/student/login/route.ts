import { type NextRequest } from "next/server";
import { resolveAccount } from "@/lib/accounts";
import { verifyPassword, sessionToken } from "@/lib/db/core";
import { asService } from "@/lib/db/pg";
import { clientIp, rateLimit } from "@/lib/security";
import { mobileJson, mobileOptions } from "../../_auth";

/**
 * Student sign-in for the HM Maths mobile app.
 *
 * Same checks as the website's loginAction (mobile number / Student ID / e-mail, trimmed-password retry,
 * the same per-IP and per-identifier rate limits), but instead of setting the `hm_session` cookie it returns
 * the session token. The app sends it back as `Cookie: hm_session=<token>`, so every existing route
 * (/api/rest, /api/video, /api/files, /auth/logout) and every RLS rule work unchanged.
 */
export const dynamic = "force-dynamic";
export const OPTIONS = mobileOptions;

export async function POST(req: NextRequest) {
  try {
    const body = await req.json().catch(() => null);
    const identifier = String(body?.identifier ?? "").trim();
    const password = String(body?.password ?? "");
    if (!identifier || !password) {
      return mobileJson({ error: "Enter your mobile number or Student ID and your password." }, 400);
    }

    const ip = await clientIp();
    if (!rateLimit(`login:${ip}`, 30, 15 * 60 * 1000) || !rateLimit(`login:${ip}:${identifier.toLowerCase()}`, 8, 15 * 60 * 1000)) {
      return mobileJson({ error: "Too many attempts. Please wait a few minutes and try again." }, 429);
    }

    const account = await resolveAccount(identifier);
    if (!account) return mobileJson({ error: "Incorrect mobile number / Student ID or password." }, 401);

    let user = await verifyPassword(account.email, password);
    if (!user && password.trim() !== password && password.trim()) {
      user = await verifyPassword(account.email, password.trim());
    }
    if (!user) return mobileJson({ error: "Incorrect mobile number / Student ID or password." }, 401);

    const profile = await asService(async (c) =>
      (await c.query("SELECT id, full_name, role, student_id FROM public.profiles WHERE id = $1", [user!.id])).rows[0]
    );
    if (!profile) return mobileJson({ error: "Account not found." }, 401);

    const token = await sessionToken(user);
    return mobileJson({
      token,
      user: { id: user.id, name: profile.full_name, role: profile.role, student_id: profile.student_id },
    });
  } catch (e: any) {
    console.error("[mobile/student/login]", e?.message);
    return mobileJson({ error: "Sign-in failed. Please try again." }, 500);
  }
}
