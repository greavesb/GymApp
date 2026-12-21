-- Retire the optional export service only after both phones have moved to FIT.
drop table if exists public.gym_strava_exports, public.gym_strava_tokens, public.gym_strava_states;
