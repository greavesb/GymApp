-- These tables are used only by the authenticated Edge Function.
create table public.gym_strava_tokens (
    user_id uuid primary key references auth.users on delete cascade,
    athlete_id bigint not null unique,
    access_token text not null,
    refresh_token text not null,
    expires_at bigint not null
);

create table public.gym_strava_states (
    state uuid primary key,
    user_id uuid not null references auth.users on delete cascade,
    expires_at timestamptz not null
);

create table public.gym_strava_exports (
    workout_id uuid primary key references public.gym_workouts(id) on delete cascade,
    user_id uuid not null references auth.users on delete cascade,
    status text not null check (status in ('sending','sent','unknown')),
    activity_id bigint,
    created_at timestamptz not null default now()
);

create unique index gym_strava_one_pending_per_user
on public.gym_strava_exports(user_id) where status = 'sending';

alter table public.gym_strava_tokens enable row level security;
alter table public.gym_strava_states enable row level security;
alter table public.gym_strava_exports enable row level security;
revoke all on public.gym_strava_tokens, public.gym_strava_states, public.gym_strava_exports
    from anon, authenticated;
grant select, insert, update, delete on public.gym_strava_tokens, public.gym_strava_states, public.gym_strava_exports to service_role;
