// Deployed copy as of 5 Dec 2026. Called by pg_net from notify_*_if_needed (no JWT, so deploy
// with --no-verify-jwt). Env: TASK_WEBHOOK_SECRET, GOOGLE_SERVICE_ACCOUNT, optional FCM_PROJECT_ID.
// functions/send-fcm/index.ts  (HTTP v1, verbose + error-proof)
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
function assertEnv(name) {
  const v = Deno.env.get(name);
  if (!v || !v.trim()) throw new Error(`Missing env: ${name}`);
  return v;
}
function b64url(x) {
  const s = typeof x === "string" ? btoa(x) : btoa(String.fromCharCode(...x));
  return s.replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}
async function importPK(pem) {
  if (!pem.includes("BEGIN PRIVATE KEY")) {
    throw new Error("GOOGLE_SERVICE_ACCOUNT.private_key has wrong format");
  }
  const raw = pem.replace("-----BEGIN PRIVATE KEY-----", "").replace("-----END PRIVATE KEY-----", "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(raw), (c)=>c.charCodeAt(0));
  return crypto.subtle.importKey("pkcs8", der, {
    name: "RSASSA-PKCS1-v1_5",
    hash: "SHA-256"
  }, false, [
    "sign"
  ]);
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
/** FCM requires message.data values to be strings. */ function toDataStrings(obj) {
  const out = {};
  for (const [k, v] of Object.entries(obj)){
    if (v === undefined) continue;
    if (v === null) {
      out[k] = "";
      continue;
    }
    const t = typeof v;
    if (t === "string" || t === "number" || t === "boolean") out[k] = String(v);
    else out[k] = JSON.stringify(v); // arrays/objects
  }
  return out;
}
async function sendHTTPv1(tokens, projectId, title, body, data, accessToken, includeChannelId) {
  const url = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;
  const results = [];
  for (const token of tokens){
    const android = {
      priority: "HIGH"
    };
    if (includeChannelId) android.notification = {
      channel_id: includeChannelId
    }; // only if your app created this channel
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
    const res = await fetch(url, {
      method: "POST",
      headers: {
        "Content-Type": "application/json; charset=utf-8",
        Authorization: `Bearer ${accessToken}`
      },
      body: JSON.stringify(payload)
    });
    const text = await res.text();
    const row = {
      ok: res.ok,
      status: res.status,
      text,
      token
    };
    results.push(row);
    if (!res.ok) {
      console.error("FCM send failed:", row);
    } else {
      console.log("FCM send ok:", {
        token,
        status: res.status
      });
    }
  }
  return results;
}

function generateTaskMessage(type, taskTitle) {
  // Fallback if no title is found
  const name = taskTitle ? `"${taskTitle}"` : "A task";

  if (type === "overdue") {
    const titles = [
      "Heads up! ⚠️",
      "Missed deadline ⏰",
      "Action required 🚨"
    ];
    const bodies = [
      `${name} is overdue. Let's get it crossed off!`,
      `You missed the deadline for ${name}. Jump back in!`,
      `${name} needs your attention. Don't let it slip!`
    ];
    return {
      title: titles[Math.floor(Math.random() * titles.length)],
      body: bodies[Math.floor(Math.random() * bodies.length)]
    };
  }

  if (type === "reminder") {
    const titles = [
      "Coming up! ⏳",
      "Friendly reminder 🔔",
      "Almost due 🎯"
    ];
    const bodies = [
      `${name} is due soon. You've got this!`,
      `Don't forget about ${name} today.`,
      `Time to wrap up ${name}. Ready to finish it?`
    ];
    return {
      title: titles[Math.floor(Math.random() * titles.length)],
      body: bodies[Math.floor(Math.random() * bodies.length)]
    };
  }

  // Fallback for "daily" or undefined types
  return {
    title: "Your tasks today 📋",
    body: "You have updates in your task list. Let's take a look."
  };
}

serve(async (req)=>{
  try {
    // Optional debug via query param
    const { searchParams } = new URL(req.url);
    const debug = searchParams.get("debug") === "1";
    // Secret header check
    const secret = Deno.env.get("TASK_WEBHOOK_SECRET");
    if (secret) {
      const incoming = req.headers.get("x-task-webhook");
      if (!incoming) {
        console.error("Missing header: x-task-webhook");
        return new Response(JSON.stringify({
          ok: false,
          error: "Missing header: x-task-webhook"
        }), {
          status: 403
        });
      }
      if (incoming !== secret) {
        console.error("Forbidden: x-task-webhook mismatch");
        return new Response(JSON.stringify({
          ok: false,
          error: "Forbidden: x-task-webhook mismatch"
        }), {
          status: 403
        });
      }
    }
    // Parse payload
    let payload;
    try {
      payload = await req.json();
    } catch  {
      const raw = await req.text();
      console.error("Invalid JSON body, raw:", raw);
      return new Response(JSON.stringify({
        ok: false,
        error: "Invalid JSON body",
        raw
      }), {
        status: 400
      });
    }
    const type = payload?.type ?? "overdue";
    const uid = payload?.user_id;
    const overrideToken = typeof payload?.token === "string" && payload.token.trim() ? payload.token.trim() : undefined;
    if (!uid && !overrideToken) {
      return new Response(JSON.stringify({
        ok: false,
        error: "Missing field: user_id (or provide 'token' to override)"
      }), {
        status: 400
      });
    }
    // Env + clients
    const SUPABASE_URL = assertEnv("SUPABASE_URL");
    const SERVICE_ROLE_KEY = assertEnv("SUPABASE_SERVICE_ROLE_KEY");
    const saRaw = assertEnv("GOOGLE_SERVICE_ACCOUNT");
    let sa;
    try {
      sa = JSON.parse(saRaw);
    } catch  {
      throw new Error("GOOGLE_SERVICE_ACCOUNT is not valid JSON");
    }
    if (!sa.client_email || !sa.private_key || !sa.token_uri) throw new Error("Invalid GOOGLE_SERVICE_ACCOUNT: missing fields");
    const projectId = Deno.env.get("FCM_PROJECT_ID") || sa.project_id;
    if (!projectId) throw new Error("Missing FCM_PROJECT_ID / project_id");
    const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);
    // Tokens
    let tokens = [];
    if (overrideToken) {
      tokens = [
        overrideToken
      ];
    } else {
      const { data, error } = await supabase.from("user_device_tokens").select("fcm_token").eq("user_id", uid);
      if (error) throw new Error(`Supabase query error: ${error.message}`);
      tokens = (data ?? []).map((r)=>r.fcm_token);
    }
    if (tokens.length === 0) {
      console.warn("No device tokens for user", {
        user_id: uid
      });
      return new Response(JSON.stringify({
        ok: true,
        info: "No device tokens for user",
        user_id: uid
      }), {
        status: 200
      });
    }
    // 1. Determine the Task Title (from payload, or lookup via DB)
    let taskTitle = payload.task_title;

    if (!taskTitle && payload.task_id) {
      // If caller didn't provide a title but gave an ID, fetch it to make the message better
      const { data: taskData, error: taskErr } = await supabase
        .from("tasks")
        .select("title")
        .eq("id", payload.task_id)
        .single();

      if (!taskErr && taskData) {
        taskTitle = taskData.title;
      }
    }

    // 2. Generate dynamic engaging content
    const dynamicMsg = generateTaskMessage(type, taskTitle);

    // 3. Build final title/body (allowing caller payload to override if they really want to)
    const title = payload.title ?? dynamicMsg.title;
    const body = payload.body ?? dynamicMsg.body;
    // Ensure data fields are strings
    const data = toDataStrings({
      type,
      user_id: uid ?? "",
      task_id: payload.task_id,
      ...payload.data,
      ...payload
    });
    // Log what we’re about to do
    if (debug) {
      console.log("About to send", {
        type,
        tokens,
        title,
        body,
        data
      });
    } else {
      console.log(`About to send type=${type} to ${tokens.length} token(s)`);
    }
    const accessToken = await getAccessToken(sa);
    const includeChannelId = undefined; // keep undefined to avoid channel drops on terminated app
    const results = await sendHTTPv1(tokens, projectId, title, body, data, accessToken, includeChannelId);
    const ok = results.every((r)=>r.ok);
    const status = ok ? 200 : 500;
    return new Response(JSON.stringify({
      ok,
      results
    }), {
      status
    });
  } catch (e) {
    console.error("send-fcm error:", e);
    return new Response(JSON.stringify({
      ok: false,
      error: String(e?.message ?? e)
    }), {
      status: 500
    });
  }
});
