// Deployed copy as of 18 Dec 2026. Sends only to tokens with daily_summary = true. Called by the pg_cron job daily_digest_0800_ist (no JWT, so
// deploy with --no-verify-jwt). Env: TASK_WEBHOOK_SECRET, GOOGLE_SERVICE_ACCOUNT, optional
// FCM_PROJECT_ID, ANDROID_CHANNEL_ID.
// functions/daily-digest/index.ts  (HTTP v1, hardened + test modes)
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
function assertEnv(name) {
  const v = Deno.env.get(name);
  if (!v || !v.trim()) throw new Error(`Missing env: ${name}`);
  return v;
}
function toDataStrings(obj) {
  const out = {};
  for (const [k, v] of Object.entries(obj))out[k] = v == null ? "" : String(v);
  return out;
}
function b64url(x) {
  const s = typeof x === "string" ? btoa(x) : btoa(String.fromCharCode(...x));
  return s.replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}
async function importPK(pem) {
  if (!pem.includes("BEGIN PRIVATE KEY")) throw new Error("GOOGLE_SERVICE_ACCOUNT.private_key has wrong format");
  const raw = pem.replace("-----BEGIN PRIVATE KEY-----", "").replace("-----END PRIVATE KEY-----", "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(raw), (c)=>c.charCodeAt(0));
  return crypto.subtle.importKey("pkcs8", der, {
    name: "RSASSA-PKCS1-v1_5",
    hash: "SHA-256"
  }, false, [
    "sign"
  ]);
}
function validateSA(sa) {
  if (!sa.client_email) throw new Error("GOOGLE_SERVICE_ACCOUNT.client_email missing");
  if (!sa.private_key) throw new Error("GOOGLE_SERVICE_ACCOUNT.private_key missing");
  if (!sa.token_uri) throw new Error("GOOGLE_SERVICE_ACCOUNT.token_uri missing");
}
async function getAccessToken(sa) {
  const now = Math.floor(Date.now() / 1000);
  const head = {
    alg: "RS256",
    typ: "JWT"
  };
  const claim = {
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: sa.token_uri,
    iat: now,
    exp: now + 3600
  };
  const unsigned = `${b64url(JSON.stringify(head))}.${b64url(JSON.stringify(claim))}`;
  const sig = new Uint8Array(await crypto.subtle.sign({
    name: "RSASSA-PKCS1-v1_5"
  }, await importPK(sa.private_key), new TextEncoder().encode(unsigned)));
  const jwt = `${unsigned}.${b64url(sig)}`;
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: {
      "Content-Type": "application/x-www-form-urlencoded"
    },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt
    })
  });
  if (!res.ok) throw new Error(`token exchange failed: ${await res.text()}`);
  const j = await res.json();
  if (!j.access_token) throw new Error("No access_token in token response");
  return j.access_token;
}
async function sendHTTPv1(tokens, projectId, title, body, data, accessToken, useChannelId, debug) {
  const url = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;
  const results = [];
  for (const token of tokens){
    const android = {
      priority: "HIGH"
    };
    if (useChannelId) android.notification = {
      channel_id: useChannelId
    }; // only if you insist on a custom channel
    const payload = {
      message: {
        token,
        notification: {
          title,
          body
        },
        android,
        data
      }
    };
    const r = await fetch(url, {
      method: "POST",
      headers: {
        "Content-Type": "application/json; charset=utf-8",
        Authorization: `Bearer ${accessToken}`
      },
      body: JSON.stringify(payload)
    });
    results.push({
      ok: r.ok,
      status: r.status,
      text: await r.text(),
      token: debug ? token : undefined
    });
  }
  return results;
}
function istDayBounds(overrideISO) {
  const base = overrideISO ? new Date(overrideISO) : new Date();
  const istNow = new Date(base.toLocaleString("en-US", {
    timeZone: "Asia/Kolkata"
  }));
  const startIST = new Date(istNow);
  startIST.setHours(0, 0, 0, 0);
  const endIST = new Date(istNow);
  endIST.setHours(23, 59, 59, 999);
  const startUTC = new Date(startIST.toLocaleString("en-US", {
    timeZone: "UTC"
  })).toISOString();
  const endUTC = new Date(endIST.toLocaleString("en-US", {
    timeZone: "UTC"
  })).toISOString();
  return {
    startUTC,
    endUTC
  };
}

function generateNotification(remaining, overdue, dueToday) {
  // Clean slate
  if (remaining === 0) {
    const titles = ["All caught up! 🎉", "Inbox Zero 🏆", "You're on fire! 🔥"];
    const bodies = [
      "Take a breather, you have no open tasks.",
      "Enjoy your day, your to-do list is clear!",
      "Great job clearing out your tasks."
    ];
    return {
      title: titles[Math.floor(Math.random() * titles.length)],
      body: bodies[Math.floor(Math.random() * bodies.length)]
    };
  }

  // High Priority: Overdue tasks exist
  if (overdue > 0) {
    const titles = [
      "Don't let things pile up! ⏳",
      "Catch-up time 🏃",
      `Action needed: ${overdue} overdue ⚠️`
    ];
    let body = `Let's knock out your overdue task${overdue > 1 ? 's' : ''} and clear your plate.`;
    if (dueToday > 0) {
      body = `You have ${dueToday} task${dueToday > 1 ? 's' : ''} due today and ${overdue} overdue. You've got this!`;
    }
    return {
      title: titles[Math.floor(Math.random() * titles.length)],
      body
    };
  }

  // Medium Priority: Tasks due today
  if (dueToday > 0) {
    const titles = ["Today's Game Plan 🎯", "Focus time 🧠", "Let's get it done! 🚀"];
    const bodies = [
      `You have ${dueToday} task${dueToday > 1 ? 's' : ''} to crush today.`,
      `Your daily agenda has ${dueToday} item${dueToday > 1 ? 's' : ''} ready to go.`,
      "Ready to tackle your goals for today?"
    ];
    return {
      title: titles[Math.floor(Math.random() * titles.length)],
      body: bodies[Math.floor(Math.random() * bodies.length)]
    };
  }

  // Low Priority: Just open backlog tasks, nothing immediately due
  const titles = ["Stay on track! 🛤️", "Keep the momentum going 💪", "A quick reminder 📝"];
  const bodies = [
    `You currently have ${remaining} open task${remaining > 1 ? 's' : ''}.`,
    "Review your backlog and plan your next move when you're ready.",
    "Small steps lead to big wins. Why not pick a task to complete today?"
  ];

  return {
    title: titles[Math.floor(Math.random() * titles.length)],
    body: bodies[Math.floor(Math.random() * bodies.length)]
  };
}

serve(async (req)=>{
  try {
    // Optional secret header protection (recommended)
    const requireSecret = !!Deno.env.get("TASK_WEBHOOK_SECRET");
    if (requireSecret) {
      const incoming = req.headers.get("x-task-webhook");
      if (!incoming) return new Response(JSON.stringify({
        ok: false,
        error: "Missing header: x-task-webhook"
      }), {
        status: 403
      });
      if (incoming !== Deno.env.get("TASK_WEBHOOK_SECRET")) return new Response(JSON.stringify({
        ok: false,
        error: "Forbidden: x-task-webhook mismatch"
      }), {
        status: 403
      });
    }
    // Required env
    const SUPABASE_URL = assertEnv("SUPABASE_URL");
    const SERVICE_ROLE_KEY = assertEnv("SUPABASE_SERVICE_ROLE_KEY");
    const saRaw = assertEnv("GOOGLE_SERVICE_ACCOUNT");
    let sa;
    try {
      sa = JSON.parse(saRaw);
    } catch  {
      throw new Error("GOOGLE_SERVICE_ACCOUNT is not valid JSON");
    }
    validateSA(sa);
    const projectId = Deno.env.get("FCM_PROJECT_ID") || sa.project_id;
    if (!projectId) throw new Error("Missing FCM_PROJECT_ID / project_id");
    // Test controls via query params
    const { searchParams } = new URL(req.url);
    const onlyUser = searchParams.get("user_id") ?? undefined; // limit to one user for testing
    const dryRun = searchParams.get("dry_run") === "1"; // compute only, no send
    const debug = searchParams.get("debug") === "1"; // include tokens in output for debugging
    const strict = searchParams.get("strict") === "1"; // treat "no tokens" as error
    const istNow = searchParams.get("ist_now") ?? undefined; // override day window
    const useChannelId = searchParams.get("use_channel") === "1" ? Deno.env.get("ANDROID_CHANNEL_ID") || "high_importance_channel" : undefined;
    const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);
    const { startUTC, endUTC } = istDayBounds(istNow);
    const nowISO = new Date().toISOString();
    // Users with a token that has Daily summary on (or filtered)
    const { data: rows, error: uerr } = await supabase.from("user_device_tokens").select("user_id").not("user_id", "is", null).eq("daily_summary", true);
    if (uerr) throw new Error(`Supabase query error (users): ${uerr.message}`);
    let userIds = [
      ...new Set((rows ?? []).map((r)=>r.user_id))
    ];
    if (onlyUser) userIds = userIds.filter((id)=>id === onlyUser);
    if (userIds.length === 0) {
      return new Response(JSON.stringify({
        ok: true,
        info: "No users with tokens",
        window: {
          startUTC,
          endUTC
        }
      }), {
        status: 200
      });
    }
    const accessToken = dryRun ? "" : await getAccessToken(sa);
    const results = [];
    let allOk = true;
    for (const uid of userIds){
      const { data: tokRows, error: tokErr } = await supabase.from("user_device_tokens").select("fcm_token").eq("user_id", uid).eq("daily_summary", true);
      if (tokErr) throw new Error(`Supabase query error (tokens): ${tokErr.message}`);
      const tokens = (tokRows ?? []).map((t)=>t.fcm_token);
      const { count: remaining } = await supabase.from("tasks").select("id", {
        count: "exact",
        head: true
      }).eq("user_id", uid).is("completed_at", null).is("deleted_at", null);
      const { count: overdue } = await supabase.from("tasks").select("id", {
        count: "exact",
        head: true
      }).eq("user_id", uid).is("completed_at", null).is("deleted_at", null).lt("due_date", nowISO);


      const { count: dueToday } = await supabase.from("tasks").select("id", {
        count: "exact",
        head: true
      }).eq("user_id", uid).is("completed_at", null).is("deleted_at", null).gte("due_date", startUTC).lte("due_date", endUTC);
      const { title, body } = generateNotification(remaining ?? 0, overdue ?? 0, dueToday ?? 0);

      if (tokens.length === 0) {
        const entry = {
          uid,
          tokens: debug ? tokens : undefined,
          remaining,
          overdue,
          due_today: dueToday,
          title,
          body,
          info: "No device tokens for user"
        };
        results.push(entry);
        if (strict) allOk = false; // treat as failure if strict mode
        continue;
      }
      if (dryRun) {
        results.push({
          uid,
          tokens: debug ? tokens : undefined,
          remaining,
          overdue,
          due_today: dueToday,
          title,
          body,
          dry_run: true
        });
      } else {
        const sendRes = await sendHTTPv1(tokens, projectId, title, body, toDataStrings({
          type: "daily",
          user_id: uid,
          remaining: remaining ?? 0,
          overdue: overdue ?? 0,
          due_today: dueToday ?? 0
        }), accessToken, useChannelId, debug);
        const ok = sendRes.every((r)=>r.ok);
        if (!ok) allOk = false;
        results.push({
          uid,
          sendRes
        });
      }
    }
    return new Response(JSON.stringify({
      ok: allOk,
      results,
      window: {
        startUTC,
        endUTC
      }
    }), {
      status: allOk ? 200 : 500
    });
  } catch (e) {
    console.error("daily-digest error:", e);
    return new Response(JSON.stringify({
      ok: false,
      error: String(e?.message ?? e)
    }), {
      status: 500
    });
  }
});
