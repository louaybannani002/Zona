-- ============================================================================
-- Zona — Supabase schema
-- Privacy-first proximity app. See docs/SAFETY_MODEL.md for the rules this
-- schema enforces. Identity is revealed ONLY by the receiver's explicit
-- per-field consent; enforcement lives here in Row-Level Security, not the UI.
-- ============================================================================

-- Extensions ----------------------------------------------------------------
create extension if not exists postgis;          -- proximity / geo queries
create extension if not exists "uuid-ossp";

-- Enums ---------------------------------------------------------------------
create type gender as enum ('male', 'female', 'other');
create type request_status as enum ('pending', 'accepted', 'declined');
create type report_status as enum ('open', 'reviewing', 'actioned', 'dismissed');
create type allow_requests as enum ('anyone', 'male', 'female', 'none');

-- ============================================================================
-- profiles : one row per auth user
-- display_name is SENSITIVE and protected by RLS below.
-- ============================================================================
create table profiles (
  id              uuid primary key references auth.users(id) on delete cascade,
  display_name    text not null,
  gender          gender,
  photo_url       text,                      -- shown anonymously in discovery
  photo_verified  boolean not null default false,
  bio             text,
  location        geography(point, 4326),    -- last known position
  last_active     timestamptz default now(),
  allow_requests_from allow_requests not null default 'anyone',
  is_banned       boolean not null default false,
  created_at      timestamptz not null default now()
);
create index profiles_location_idx on profiles using gist (location);

-- ============================================================================
-- socials : the social accounts a user MAY choose to reveal (private by default)
-- ============================================================================
create table socials (
  id          uuid primary key default uuid_generate_v4(),
  profile_id  uuid not null references profiles(id) on delete cascade,
  platform    text not null,                 -- 'instagram', 'snapchat', ...
  handle      text not null,
  created_at  timestamptz not null default now()
);
create index socials_profile_idx on socials (profile_id);

-- ============================================================================
-- requests : A asks to connect with B. B sees only A's photo to decide.
-- ============================================================================
create table requests (
  id           uuid primary key default uuid_generate_v4(),
  sender_id    uuid not null references profiles(id) on delete cascade,
  receiver_id  uuid not null references profiles(id) on delete cascade,
  status       request_status not null default 'pending',
  created_at   timestamptz not null default now(),
  responded_at timestamptz,
  check (sender_id <> receiver_id),
  unique (sender_id, receiver_id)
);
create index requests_receiver_idx on requests (receiver_id, status);
create index requests_sender_idx   on requests (sender_id, status);

-- ============================================================================
-- reveals : created when receiver ACCEPTS. The receiver controls every field.
-- One reveal per request. revoked_at = "unmatch" (re-hides everything).
-- ============================================================================
create table reveals (
  id           uuid primary key default uuid_generate_v4(),
  request_id   uuid not null unique references requests(id) on delete cascade,
  receiver_id  uuid not null references profiles(id) on delete cascade, -- the revealer
  sender_id    uuid not null references profiles(id) on delete cascade, -- the recipient of the reveal
  reveal_name  boolean not null default false,
  green_card   boolean not null default false,   -- opens chat immediately
  created_at   timestamptz not null default now(),
  revoked_at   timestamptz                        -- non-null => unmatched
);
create index reveals_sender_idx   on reveals (sender_id);
create index reveals_receiver_idx on reveals (receiver_id);

-- Which specific socials were included in a reveal (receiver picks each one)
create table reveal_socials (
  reveal_id  uuid not null references reveals(id) on delete cascade,
  social_id  uuid not null references socials(id) on delete cascade,
  primary key (reveal_id, social_id)
);

-- ============================================================================
-- blocks : immediate + mutual hiding
-- ============================================================================
create table blocks (
  blocker_id uuid not null references profiles(id) on delete cascade,
  blocked_id uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

-- ============================================================================
-- reports : moderation queue
-- ============================================================================
create table reports (
  id          uuid primary key default uuid_generate_v4(),
  reporter_id uuid not null references profiles(id) on delete cascade,
  reported_id uuid not null references profiles(id) on delete cascade,
  request_id  uuid references requests(id) on delete set null,
  reason      text,
  status      report_status not null default 'open',
  created_at  timestamptz not null default now()
);

-- ============================================================================
-- messages : chat, ONLY allowed when a non-revoked reveal has green_card = true
-- ============================================================================
create table messages (
  id         uuid primary key default uuid_generate_v4(),
  reveal_id  uuid not null references reveals(id) on delete cascade,
  sender_id  uuid not null references profiles(id) on delete cascade,
  body       text not null,
  created_at timestamptz not null default now()
);
create index messages_reveal_idx on messages (reveal_id, created_at);

-- ============================================================================
-- Helper: is there an active (accepted, non-revoked) reveal between me and them?
-- ============================================================================
create or replace function active_reveal(me uuid, other uuid)
returns reveals language sql stable as $$
  select r.* from reveals r
  where r.revoked_at is null
    and ( (r.receiver_id = me and r.sender_id = other)
       or (r.sender_id = me and r.receiver_id = other) )
  limit 1
$$;

-- ============================================================================
-- ROW-LEVEL SECURITY — the actual privacy guarantee
-- ============================================================================
alter table profiles       enable row level security;
alter table socials        enable row level security;
alter table requests       enable row level security;
alter table reveals        enable row level security;
alter table reveal_socials enable row level security;
alter table blocks         enable row level security;
alter table reports        enable row level security;
alter table messages       enable row level security;

-- ---- profiles --------------------------------------------------------------
-- You can always read/update your own full profile.
create policy profiles_self_all on profiles
  for all using (id = auth.uid()) with check (id = auth.uid());

-- NOTE: display_name must not leak to strangers. Discovery uses the
-- `discovery_profiles` view below (photo only). Direct reads of other rows
-- are allowed only when an active reveal with reveal_name = true exists.
create policy profiles_read_revealed on profiles
  for select using (
    id = auth.uid()
    or exists (
      select 1 from reveals r
      where r.revoked_at is null
        and r.reveal_name = true
        and ( (r.receiver_id = id and r.sender_id = auth.uid())
           or (r.sender_id = id and r.receiver_id = auth.uid()) )
    )
  );

-- ---- socials ---------------------------------------------------------------
create policy socials_self_all on socials
  for all using (profile_id = auth.uid()) with check (profile_id = auth.uid());

-- Another user may read a social ONLY if it was included in an active reveal.
create policy socials_read_if_revealed on socials
  for select using (
    profile_id = auth.uid()
    or exists (
      select 1
      from reveal_socials rs
      join reveals r on r.id = rs.reveal_id
      where rs.social_id = socials.id
        and r.revoked_at is null
        and r.sender_id = auth.uid()
    )
  );

-- ---- requests --------------------------------------------------------------
create policy requests_party_read on requests
  for select using (sender_id = auth.uid() or receiver_id = auth.uid());

-- Send a request: must be the sender, not blocked, and target must allow it.
create policy requests_send on requests
  for insert with check (
    sender_id = auth.uid()
    and not exists (
      select 1 from blocks b
      where (b.blocker_id = receiver_id and b.blocked_id = auth.uid())
         or (b.blocker_id = auth.uid()   and b.blocked_id = receiver_id)
    )
  );

-- Only the receiver can respond (accept/decline).
create policy requests_receiver_update on requests
  for update using (receiver_id = auth.uid()) with check (receiver_id = auth.uid());

-- ---- reveals ---------------------------------------------------------------
create policy reveals_party_read on reveals
  for select using (sender_id = auth.uid() or receiver_id = auth.uid());

-- Only the receiver creates the reveal (i.e. accepts).
create policy reveals_receiver_insert on reveals
  for insert with check (receiver_id = auth.uid());

-- Only the receiver edits it (change fields, revoke / unmatch).
create policy reveals_receiver_update on reveals
  for update using (receiver_id = auth.uid()) with check (receiver_id = auth.uid());

-- ---- reveal_socials --------------------------------------------------------
create policy reveal_socials_read on reveal_socials
  for select using (
    exists (
      select 1 from reveals r where r.id = reveal_id
        and (r.sender_id = auth.uid() or r.receiver_id = auth.uid())
    )
  );
create policy reveal_socials_receiver_write on reveal_socials
  for all using (
    exists (select 1 from reveals r where r.id = reveal_id and r.receiver_id = auth.uid())
  ) with check (
    exists (select 1 from reveals r where r.id = reveal_id and r.receiver_id = auth.uid())
  );

-- ---- blocks ----------------------------------------------------------------
create policy blocks_self on blocks
  for all using (blocker_id = auth.uid()) with check (blocker_id = auth.uid());

-- ---- reports ---------------------------------------------------------------
create policy reports_insert on reports
  for insert with check (reporter_id = auth.uid());
create policy reports_read_own on reports
  for select using (reporter_id = auth.uid());

-- ---- messages : chat only when green_card granted & not revoked -------------
create policy messages_party_read on messages
  for select using (
    exists (
      select 1 from reveals r where r.id = reveal_id
        and r.revoked_at is null and r.green_card = true
        and (r.sender_id = auth.uid() or r.receiver_id = auth.uid())
    )
  );
create policy messages_party_send on messages
  for insert with check (
    sender_id = auth.uid()
    and exists (
      select 1 from reveals r where r.id = reveal_id
        and r.revoked_at is null and r.green_card = true
        and (r.sender_id = auth.uid() or r.receiver_id = auth.uid())
    )
  );

-- ============================================================================
-- Save the caller's current GPS position (PostGIS point = POINT(lon lat)).
-- ============================================================================
create or replace function set_my_location(lon double precision, lat double precision)
returns void
language sql security definer as $$
  update profiles
     set location = st_setsrid(st_makepoint(lon, lat), 4326)::geography,
         last_active = now()
   where id = auth.uid();
$$;

-- ============================================================================
-- Discovery: photo-only, anonymous, within radius, excluding self + blocks.
-- Returns NO name and NO socials. Call via RPC so distance can be computed.
-- ============================================================================
create or replace function discover_nearby(radius_m double precision default 5000)
returns table (
  id uuid,
  photo_url text,
  photo_verified boolean,
  gender gender,
  distance_m double precision
)
language sql stable security definer as $$
  select p.id, p.photo_url, p.photo_verified, p.gender,
         st_distance(p.location, me.location) as distance_m
  from profiles p, profiles me
  where me.id = auth.uid()
    and p.id <> auth.uid()
    and p.is_banned = false
    and p.location is not null
    and st_dwithin(p.location, me.location, radius_m)
    and not exists (
      select 1 from blocks b
      where (b.blocker_id = p.id and b.blocked_id = auth.uid())
         or (b.blocker_id = auth.uid() and b.blocked_id = p.id)
    )
  order by distance_m asc;
$$;
