# Website change the app needs

The app talks to the same HM Maths website (`https://hasithamathx.lk`) and uses the same
session, routes and database rules as the browser. Only one thing is missing on the website:
a sign-in route for **students** that returns the session instead of setting a cookie.
(The existing `/api/mobile/auth/login` only lets staff in.)

## Add it

Copy this one file into the `hm-maths-lms-v2` project, at the same path:

```
backend/src/app/api/mobile/student/login/route.ts  →  src/app/api/mobile/student/login/route.ts
```

Then build and deploy the website as usual. Nothing else changes: no database migration,
no new environment variables.

## What it does

- Accepts `POST { identifier, password }` where identifier is the mobile number, 8-digit Student ID or e-mail.
- Same checks as the website's login form: account lookup, password check (with the trimmed-password retry)
  and the same rate limits (30 tries per IP and 8 per IP + identifier, per 15 minutes).
- Returns `{ token, user }`. The app stores the token in the phone's secure storage and sends it back as
  `Cookie: hm_session=<token>`, so `/api/rest/*`, `/api/video/*`, `/api/files/*` and `/auth/logout`
  work exactly as they do for the browser, with the same row-level security.
- Sessions are the normal 30-day `auth.sessions` rows, so signing out (or an admin revoking sessions)
  works the same way.

Until this route is live, the app shows "App sign-in isn't switched on yet" on the sign-in screen.
