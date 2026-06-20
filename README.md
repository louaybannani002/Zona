# Zona

A privacy-first, proximity-based social app.

You see people who are **near you** — but only their photo. Your **name and
social accounts stay hidden** until *you* choose to reveal them, field by field.

## Core idea

1. **Discover** nearby people — photo only, no names.
2. **Request** someone you'd like to connect with — they see only your photo.
3. **Reveal** — if they accept, *they* decide what you get: their name, specific
   socials, and optionally a **green card** that opens a chat right away.

Decline a request and the sender gets nothing — plus the receiver can report/block.

See **[docs/SAFETY_MODEL.md](docs/SAFETY_MODEL.md)** for the full safety design.

## Tech stack

- **Mobile:** Flutter (iOS + Android)
- **Backend:** Supabase (Postgres + PostGIS, Auth, Storage, Realtime)
- **Auth:** Google / Gmail sign-in
- **Geo:** PostGIS proximity queries
- **Push:** FCM

## Repo layout

| Path | What |
|------|------|
| `docs/SAFETY_MODEL.md` | The privacy/safety rules (source of truth) |
| `docs/SETUP.md`        | How to run the app locally |
| `supabase/schema.sql`  | Database schema + Row-Level Security that enforces the rules |
| `lib/`                 | The Flutter app (config, models, services, screens) |

## Getting started

See **[docs/SETUP.md](docs/SETUP.md)** to create the Supabase project and run
the app.

## Status

Working v1 skeleton: Google sign-in, profile setup, photo-only discovery,
requests, the consent-based reveal (name / socials / green-card chat), and
real-time chat — all wired to the Supabase schema. Native config (location
permissions, Google OAuth redirects) still needs filling in per `docs/SETUP.md`.
