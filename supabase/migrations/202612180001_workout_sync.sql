-- Accounts and the two members are provisioned by the project administrator.
-- No client can create households or add a member through the Data API.
create table public.gym_households (
    id uuid primary key default gen_random_uuid()
);

create table public.gym_members (
    user_id uuid primary key references auth.users(id) on delete cascade,
    household_id uuid not null references public.gym_households(id) on delete cascade,
    slot smallint not null check (slot in (1, 2)),
    unique (household_id, slot),
    display_name text not null check (length(display_name) between 1 and 60),
    unique (user_id, household_id)
);

create table public.gym_workouts (
    id uuid primary key,
    household_id uuid not null references public.gym_households(id) on delete cascade,
    lifter_id uuid not null,
    recorded_by uuid not null default auth.uid(),
    started_at timestamptz not null,
    finished_at timestamptz not null check (finished_at >= started_at),
    session jsonb not null check (
        pg_column_size(session) <= 65536 and jsonb_typeof(session) = 'object'
        and session ? 'id' and (session ->> 'id')::uuid = id
        and session ? 'lifter' and (session ->> 'lifter')::uuid = lifter_id
        and session ? 'slots' and jsonb_typeof(session -> 'slots') = 'array'
        and not (session ? 'healthID')
    ),
    constraint gym_workout_member foreign key (lifter_id, household_id)
        references public.gym_members(user_id, household_id) on delete cascade,
    constraint gym_recorded_by_member foreign key (recorded_by, household_id)
        references public.gym_members(user_id, household_id) on delete cascade
);

alter table public.gym_households enable row level security;
alter table public.gym_members enable row level security;
alter table public.gym_workouts enable row level security;

create schema if not exists gym_private;
revoke all on schema gym_private from public;
grant usage on schema gym_private to authenticated;

create function gym_private.household_for_me()
returns uuid language sql stable security definer
set search_path = ''
as $$
    select household_id from public.gym_members where user_id = (select auth.uid())
$$;
revoke all on function gym_private.household_for_me() from public;
grant execute on function gym_private.household_for_me() to authenticated;

revoke all on public.gym_households, public.gym_members, public.gym_workouts from anon, authenticated;
grant select on public.gym_members, public.gym_workouts to authenticated;
grant insert (id, household_id, lifter_id, started_at, finished_at, session)
    on public.gym_workouts to authenticated;

create policy members_see_pair on public.gym_members for select to authenticated
using (household_id = (select gym_private.household_for_me()));

create policy members_read_workouts on public.gym_workouts for select to authenticated
using (household_id = (select gym_private.household_for_me()));

create policy members_log_workouts on public.gym_workouts for insert to authenticated
with check (
    household_id = (select gym_private.household_for_me()) and recorded_by = (select auth.uid())
);
