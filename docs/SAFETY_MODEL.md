# Zona — Safety & Privacy Model

Zona is a proximity-based social app. Its single most important design rule is:

> **A person's identity is revealed only by their own explicit, per-field consent.
> Until then, others can see a photo and nothing else.**

This document is the source of truth for that model. Every feature and every
database rule must respect it.

---

## 1. The three stages

### Stage 1 — Discovery (anonymous)
- A user sees other users who are physically **nearby**.
- For each nearby user they see **only the photo**.
- **No name, no socials, no contact, no chat.**
- Photo visibility is **symmetric**: both people see each other's photo.

### Stage 2 — Request
- User A sends a **request** to user B.
- B sees A's **photo only** and decides: **accept**, **decline**, or **ignore**.

### Stage 3 — Reveal (consent-gated, controlled by the receiver)
When B **accepts**, B independently chooses what to reveal. Three separate toggles:

| Toggle | Meaning |
|--------|---------|
| **Name** | B's display name becomes visible to A. |
| **Socials** | Only the **specific** social accounts B selects become visible. |
| **Green card (chat)** | A one-tap grant that **opens a chat** with A immediately. |

B can grant any combination — e.g. name + Instagram but no chat, or everything at once.
A can **never** obtain B's name or socials by browsing; identity only ever flows
**after** B's explicit acceptance, and only the fields B picked.

### Decline / ignore
- A receives **nothing** — no name, no socials, no second look.
- B can additionally **report** and/or **block** A in the same action.

---

## 2. Who can do what

- **Discovery & requests:** anyone can discover and request anyone nearby
  (subject to each user's "who can request me" preference and blocks).
- **The reveal is always controlled by the receiver of the request.**
  The receiver is the only one who can unlock their own identity.

---

## 3. v1 safety features (committed)

1. **Block & report** — any user can block/report anyone. Blocks are mutual and
   immediate: blocked users disappear from discovery and cannot send requests.
   Reports go to a moderation queue.
2. **Photo verification** — a selfie verification flow so photos are real.
   v1 = manual review; AI face-match can come later. Unverified users are flagged.
3. **No screenshots in chat** — best-effort screenshot flagging/blocking on the
   chat and reveal screens (platform-limited, but enforced where possible).
4. **Unmatch anytime** — the receiver can revoke a reveal at any time. Revoking
   closes the chat and re-hides name + socials. The other person loses access
   immediately.

---

## 4. Enforcement principle (non-negotiable)

The reveal rules are enforced in the **database** via Supabase
**Row-Level Security (RLS)** — not merely hidden in the app UI.

Concretely:
- The `profiles` table never returns another user's `display_name` unless an
  **accepted, non-revoked reveal** exists between the two users with
  `reveal_name = true`.
- A user's `socials` rows are only readable by another user if that specific
  social was included in an accepted reveal.
- Chat messages are only readable/writable by the two users of a match where
  `green_card = true` and the match is not revoked.

If a malicious user calls the API directly, the database itself refuses to
return identity data. The UI is a convenience; the RLS is the guarantee.

See `supabase/schema.sql` for the implementing policies.
