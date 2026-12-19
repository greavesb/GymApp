import { createClient } from "jsr:@supabase/supabase-js@2";

const env = (key: string) => Deno.env.get(key) ?? "";
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const reply = (status: number, message: string, extra = {}) =>
  Response.json({ message, ...extra }, { status, headers: { "Cache-Control": "no-store" } });
const redirect = (result: "connected" | "failed") =>
  new Response(null, { status: 303, headers: { Location: "gymapp://strava/" + result, "Cache-Control": "no-store" } });

interface StravaToken {
  access_token: string;
  refresh_token: string;
  expires_at: number;
  athlete?: { id: number };
}

async function exchange(params: Record<string, string>): Promise<StravaToken | null> {
  const response = await fetch("https://www.strava.com/oauth/token", {
    method: "POST",
    body: new URLSearchParams({
      client_id: env("STRAVA_CLIENT_ID"),
      client_secret: env("STRAVA_CLIENT_SECRET"),
      ...params,
    }),
    signal: AbortSignal.timeout(15_000),
  });
  if (!response.ok) return null;
  const result = await response.json();
  if (typeof result.access_token !== "string" || typeof result.refresh_token !== "string" ||
      !Number.isSafeInteger(result.expires_at)) return null;
  return result;
}

function localStart(start: Date, zone: unknown): string {
  if (typeof zone !== "string" || zone.length > 80) return start.toISOString();
  try {
    const parts = Object.fromEntries(new Intl.DateTimeFormat("en-CA", {
      timeZone: zone, year: "numeric", month: "2-digit", day: "2-digit",
      hour: "2-digit", minute: "2-digit", second: "2-digit", hourCycle: "h23",
      timeZoneName: "longOffset",
    }).formatToParts(start).map(({ type, value }) => [type, value]));
    const offset = parts.timeZoneName === "GMT" ? "Z" : parts.timeZoneName.replace("GMT", "");
    return `${parts.year}-${parts.month}-${parts.day}T${parts.hour}:${parts.minute}:${parts.second}${offset}`;
  } catch {
    return start.toISOString();
  }
}

Deno.serve(async (request) => {
  try {
    const project = env("SUPABASE_URL");
    const clientID = env("STRAVA_CLIENT_ID");
    if (!project || !clientID || !env("STRAVA_CLIENT_SECRET") || !env("SUPABASE_SERVICE_ROLE_KEY")) {
      return reply(503, "Strava is not configured.");
    }
    const db = createClient(project, env("SUPABASE_SERVICE_ROLE_KEY"), {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const url = new URL(request.url);
    const action = url.pathname.split("/").at(-1);

    if (request.method === "GET" && action === "callback") {
      const code = url.searchParams.get("code");
      const state = url.searchParams.get("state") ?? "";
      const scope = url.searchParams.get("scope") ?? "";
      if (!code || !uuid.test(state) || !scope.split(",").includes("activity:write")) return redirect("failed");
      const { data: pending, error } = await db.from("gym_strava_states").delete()
        .eq("state", state).gt("expires_at", new Date().toISOString()).select("user_id").maybeSingle();
      if (error || !pending) return redirect("failed");
      const token = await exchange({ code, grant_type: "authorization_code" });
      if (!token?.athlete || !Number.isSafeInteger(token.athlete.id)) return redirect("failed");
      const { error: saved } = await db.from("gym_strava_tokens").upsert({
        user_id: pending.user_id,
        athlete_id: token.athlete.id,
        access_token: token.access_token,
        refresh_token: token.refresh_token,
        expires_at: token.expires_at,
      });
      return redirect(saved ? "failed" : "connected");
    }

    if (request.method !== "POST") return reply(405, "Use POST.");
    const authorization = request.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) return reply(401, "Sign in again.");
    const { data: auth, error: invalid } = await db.auth.getUser(authorization.slice(7));
    if (invalid || !auth.user) return reply(401, "Sign in again.");
    const userId = auth.user.id;
    const { data: member, error: memberError } = await db.from("gym_members").select("user_id")
      .eq("user_id", userId).maybeSingle();
    if (memberError || !member) return reply(403, "Use your invited GymApp account.");

    if (action === "connect") {
      const state = crypto.randomUUID();
      const { error } = await db.from("gym_strava_states").insert({
        state, user_id: userId, expires_at: new Date(Date.now() + 10 * 60_000).toISOString(),
      });
      if (error) return reply(503, "Could not start Strava authorization.");
      const authorize = new URL("https://www.strava.com/oauth/mobile/authorize");
      authorize.search = new URLSearchParams({
        client_id: clientID,
        redirect_uri: new URL("/functions/v1/gym-strava/callback", project).href,
        response_type: "code",
        approval_prompt: "auto",
        scope: "activity:write",
        state,
      }).toString();
      return reply(200, "Authorize GymApp in Strava.", { url: authorize.href });
    }
    if (action !== "export") return reply(404, "Unknown operation.");
    const { workoutID } = await request.json();
    if (typeof workoutID !== "string" || !uuid.test(workoutID)) return reply(400, "Select a saved workout.");
    const { data: workout, error: missingWorkout } = await db.from("gym_workouts")
      .select("started_at,finished_at,session").eq("id", workoutID).eq("lifter_id", userId).maybeSingle();
    if (missingWorkout || !workout) return reply(404, "Sync your own workout first.");
    const { data: original, error: tokenError } = await db.from("gym_strava_tokens").select("*")
      .eq("user_id", userId).maybeSingle();
    if (tokenError || !original) return reply(409, "Connect your Strava account first.");

    const { error: reserved } = await db.from("gym_strava_exports").insert({
      workout_id: workoutID, user_id: userId, status: "sending",
    });
    if (reserved) {
      const { data: previous } = await db.from("gym_strava_exports").select("status").eq("workout_id", workoutID).maybeSingle();
      if (previous?.status === "sent") return reply(200, "Already exported to Strava.");
      return reply(409, "An export may already exist. Check Strava before retrying.");
    }

    let sentToProvider = false;
    async function clearReservation() {
      await db.from("gym_strava_exports").delete().eq("workout_id", workoutID).eq("status", "sending");
    }
    try {
      let access = original.access_token;
      if (original.expires_at < Math.floor(Date.now() / 1000) + 60) {
        const renewed = await exchange({ refresh_token: original.refresh_token, grant_type: "refresh_token" });
        if (!renewed) {
          await clearReservation();
          return reply(409, "Reconnect Strava and try again.");
        }
        const { error } = await db.from("gym_strava_tokens").update({
          access_token: renewed.access_token, refresh_token: renewed.refresh_token, expires_at: renewed.expires_at,
        }).eq("user_id", userId);
        if (error) throw Error("Could not save refreshed token");
        access = renewed.access_token;
      }
      const start = new Date(workout.started_at);
      const duration = Math.round((Date.parse(workout.finished_at) - start.getTime()) / 1000);
      if (!Number.isFinite(duration) || duration < 1) {
        await clearReservation();
        return reply(422, "Workout duration must be greater than zero.");
      }
      sentToProvider = true;
      const response = await fetch("https://www.strava.com/api/v3/activities", {
        method: "POST",
        headers: { Authorization: "Bearer " + access },
        body: new URLSearchParams({
          name: "Weight Training",
          sport_type: "WeightTraining",
          start_date_local: localStart(start, workout.session?.timeZoneID),
          elapsed_time: String(duration),
        }),
        signal: AbortSignal.timeout(15_000),
      });
      if (!response.ok) {
        if ([400, 401, 403, 422, 429].includes(response.status)) {
          await clearReservation();
          return reply(502, "Strava rejected the activity. Check the account connection and retry.");
        }
        throw Error("Ambiguous provider response");
      }
      const activity = await response.json();
      if (!Number.isSafeInteger(activity.id)) throw Error("Unrecognized activity ID");
      const { error } = await db.from("gym_strava_exports").update({ status: "sent", activity_id: activity.id })
        .eq("workout_id", workoutID);
      if (error) throw Error("Could not confirm export");
      return reply(200, "Exported to Strava.");
    } catch {
      if (sentToProvider) {
        await db.from("gym_strava_exports").update({ status: "unknown" }).eq("workout_id", workoutID);
        return reply(409, "Strava may have accepted this activity. Check Strava before retrying.");
      }
      await clearReservation();
      return reply(503, "Strava export could not start.");
    }
  } catch {
    return reply(503, "Strava is temporarily unavailable.");
  }
});
