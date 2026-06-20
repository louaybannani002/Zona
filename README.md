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
| `supabase/schema.sql`  | Database schema + Row-Level Security that enforces the rules |

## Status

Pre-development. Safety model and database schema defined; Flutter app not yet
scaffolded.
