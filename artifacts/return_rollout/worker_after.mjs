var __defProp = Object.defineProperty;
var __name = (target, value) => __defProp(target, "name", { value, configurable: true });

// src/http.js
var encoder = new TextEncoder();
function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" }
  });
}
__name(json, "json");
async function readJson(request) {
  try {
    return await request.json();
  } catch (_) {
    throw httpError(400, "Invalid JSON body");
  }
}
__name(readJson, "readJson");
function httpError(status, message) {
  return Object.assign(new Error(message), { status });
}
__name(httpError, "httpError");
function requiredEnv(env, name) {
  const value = env[name];
  if (!value) throw httpError(500, `Missing ${name}`);
  return String(value).replace(/\/$/, "");
}
__name(requiredEnv, "requiredEnv");
function requiredSecret(value, name) {
  if (!value || String(value).length < 24) {
    throw httpError(500, `Missing or weak ${name}`);
  }
  return String(value);
}
__name(requiredSecret, "requiredSecret");
function safeSegment(value) {
  const segment = String(value ?? "");
  if (!/^[a-zA-Z0-9_-]{1,128}$/.test(segment)) {
    throw httpError(400, "Invalid object segment");
  }
  return segment;
}
__name(safeSegment, "safeSegment");
function safeStringEqual(left, right) {
  const a = encoder.encode(String(left ?? ""));
  const b = encoder.encode(String(right ?? ""));
  if (a.length !== b.length) return false;
  let difference = 0;
  for (let index = 0; index < a.length; index += 1) {
    difference |= a[index] ^ b[index];
  }
  return difference === 0;
}
__name(safeStringEqual, "safeStringEqual");
function parseObjectUri(value) {
  let uri;
  try {
    uri = new URL(String(value));
  } catch (_) {
    throw httpError(400, "Invalid object URI");
  }
  if (uri.protocol !== "r2:" || !uri.hostname || uri.pathname === "/") {
    throw httpError(400, "Invalid object URI");
  }
  return {
    bucket: uri.hostname,
    key: uri.pathname.slice(1).split("/").map(decodeURIComponent).join("/")
  };
}
__name(parseObjectUri, "parseObjectUri");
function objectUri(bucket, key) {
  const encodedKey = key.split("/").map(encodeURIComponent).join("/");
  return `r2://${bucket}/${encodedKey}`;
}
__name(objectUri, "objectUri");
async function gzip(bytes) {
  const stream = new Blob([bytes]).stream().pipeThrough(new CompressionStream("gzip"));
  return new Response(stream).arrayBuffer();
}
__name(gzip, "gzip");
function corsHeaders(origin, configuredOrigins = "") {
  const allowed = configuredOrigins.split(",").map((item) => item.trim()).filter(Boolean);
  const headers = {
    "access-control-allow-headers": "authorization,content-type,x-gps-ingest-secret,x-r2-internal-secret",
    "access-control-allow-methods": "GET,POST,PUT,OPTIONS",
    "access-control-max-age": "86400",
    vary: "Origin"
  };
  if (origin && allowed.some((rule) => originMatchesRule(origin, rule))) {
    headers["access-control-allow-origin"] = origin;
  }
  return headers;
}
__name(corsHeaders, "corsHeaders");
function originMatchesRule(origin, rule) {
  if (origin === rule) return true;
  if (!rule.endsWith(":*")) return false;
  try {
    const candidate = new URL(origin);
    const expectedBase = rule.slice(0, -2);
    const candidateBase = `${candidate.protocol}//${candidate.hostname}`;
    return candidateBase === expectedBase && (candidate.port === "" || /^\d+$/.test(candidate.port));
  } catch (_) {
    return false;
  }
}
__name(originMatchesRule, "originMatchesRule");
function appendHeaders(target, source) {
  for (const [key, value] of Object.entries(source)) target.set(key, value);
}
__name(appendHeaders, "appendHeaders");

// src/gps.js
var gpsBucketAlias = "gps";
async function storeGpsChunk(request, env) {
  const secret = request.headers.get("x-gps-ingest-secret");
  if (!secret || !safeStringEqual(secret, env.GPS_INGEST_SECRET)) {
    throw httpError(401, "Invalid GPS ingest secret");
  }
  const body = await readJson(request);
  if (!Array.isArray(body.points) || body.points.length === 0 || body.points.length > 5e3) {
    throw httpError(400, "GPS chunk must contain between 1 and 5000 points");
  }
  const points = body.points.map(validateGpsPoint);
  const batchId = body.batch_id;
  if (batchId != null && !/^[a-f0-9]{64}$/.test(batchId)) {
    throw httpError(400, "Invalid GPS batch ID");
  }
  const receivedAt = /* @__PURE__ */ new Date();
  const grouped = groupByOrder(points);
  const objects = [];
  for (const [orderId, orderPoints] of grouped) {
    const object = await storeOrderChunk(
      env.GPS_BUCKET,
      orderId,
      orderPoints,
      receivedAt,
      batchId
    );
    objects.push(object);
  }
  return json({ objects, pointCount: points.length }, 201);
}
__name(storeGpsChunk, "storeGpsChunk");
function groupByOrder(points) {
  const grouped = /* @__PURE__ */ new Map();
  for (const point of points) {
    const orderPoints = grouped.get(point.order_id) ?? [];
    orderPoints.push(point);
    grouped.set(point.order_id, orderPoints);
  }
  return grouped;
}
__name(groupByOrder, "groupByOrder");
async function storeOrderChunk(bucket, orderId, points, receivedAt, batchId) {
  const objectDate = batchId ? new Date(points[0].created_at) : receivedAt;
  const day = objectDate.toISOString().slice(0, 10).replaceAll("-", "/");
  const timestamp = receivedAt.toISOString().replaceAll(":", "-");
  const key = `orders/${safeSegment(orderId)}/gps/${day}/${batchId ?? `${timestamp}_${crypto.randomUUID()}`}.jsonl.gz`;
  const jsonl = points.map((point) => JSON.stringify(point)).join("\n") + "\n";
  const compressed = await gzip(encoder.encode(jsonl));
  await bucket.put(key, compressed, {
    httpMetadata: {
      contentType: "application/x-ndjson",
      contentEncoding: "gzip"
    },
    customMetadata: {
      orderId,
      pointCount: String(points.length),
      receivedAt: receivedAt.toISOString()
    }
  });
  return {
    objectUri: objectUri(gpsBucketAlias, key),
    orderId,
    pointCount: points.length
  };
}
__name(storeOrderChunk, "storeOrderChunk");
function validateGpsPoint(point) {
  const lat = Number(point?.lat);
  const lng = Number(point?.lng);
  if (!point?.driver_id || !point?.order_id || !Number.isFinite(lat) || !Number.isFinite(lng)) {
    throw httpError(400, "Invalid GPS point");
  }
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
    throw httpError(400, "GPS coordinates are outside valid bounds");
  }
  return {
    driver_id: String(point.driver_id),
    user_id: point.user_id == null ? null : String(point.user_id),
    order_id: safeSegment(point.order_id),
    lat,
    lng,
    heading: finiteOrNull(point.heading),
    speed: finiteOrNull(point.speed),
    created_at: new Date(point.created_at ?? Date.now()).toISOString()
  };
}
__name(validateGpsPoint, "validateGpsPoint");
function finiteOrNull(value) {
  if (value == null) return null;
  const number = Number(value);
  return Number.isFinite(number) ? number : null;
}
__name(finiteOrNull, "finiteOrNull");

// src/supabase_auth.js
async function requireUser(request, env) {
  const authorization = request.headers.get("authorization");
  if (!authorization?.startsWith("Bearer ")) {
    throw httpError(401, "Missing bearer token");
  }
  const response = await fetch(
    `${requiredEnv(env, "SUPABASE_URL")}/auth/v1/user`,
    {
      headers: {
        authorization,
        apikey: requiredEnv(env, "SUPABASE_ANON_KEY")
      }
    }
  );
  if (!response.ok) throw httpError(401, "Invalid or expired session");
  const user = await response.json();
  if (!user?.id) throw httpError(401, "Invalid user response");
  return user;
}
__name(requireUser, "requireUser");
async function currentRole(userId, request, env) {
  const rows = await restRows(
    `users?id=eq.${encodeURIComponent(userId)}&select=role&limit=1`,
    request,
    env
  );
  return rows[0]?.role ?? null;
}
__name(currentRole, "currentRole");
async function requireRestRow(path, request, env) {
  const rows = await restRows(`${path}&limit=1`, request, env);
  if (rows.length === 0) {
    throw httpError(403, "Resource is not available to this user");
  }
  return rows[0];
}
__name(requireRestRow, "requireRestRow");
async function restRows(path, request, env) {
  const authorization = request.headers.get("authorization");
  const response = await fetch(
    `${requiredEnv(env, "SUPABASE_URL")}/rest/v1/${path}`,
    {
      headers: {
        authorization,
        apikey: requiredEnv(env, "SUPABASE_ANON_KEY")
      }
    }
  );
  if (!response.ok) {
    throw httpError(
      response.status === 401 ? 401 : 403,
      "Database authorization failed"
    );
  }
  const rows = await response.json();
  return Array.isArray(rows) ? rows : [];
}
__name(restRows, "restRows");

// src/gps_history.js
async function readGpsHistory(request, env) {
  const user = await requireUser(request, env);
  const role = await currentRole(user.id, request, env);
  if (!["support", "admin"].includes(role)) throw httpError(403, "Support access required");
  const body = await readJson(request);
  const orderId = safeSegment(body.orderId);
  await requireRestRow(`orders?id=eq.${encodeURIComponent(orderId)}&select=id`, request, env);
  const cursor = body.cursor;
  if (cursor != null && (typeof cursor !== "string" || cursor.length > 4096)) {
    throw httpError(400, "Invalid cursor");
  }
  const page = await env.GPS_BUCKET.list({
    prefix: `orders/${orderId}/gps/`,
    limit: 20,
    ...cursor ? { cursor } : {}
  });
  const now = Date.now();
  const cutoff = now - 14 * 864e5;
  const points = [];
  let unavailableChunks = 0;
  for (const entry of page.objects) {
    if (!entry.key.startsWith(`orders/${orderId}/gps/`)) {
      throw httpError(403, "Invalid archive scope");
    }
  }
  for (let offset = 0; offset < page.objects.length; offset += 4) {
    const batch = await Promise.all(page.objects.slice(offset, offset + 4).map((entry) => readChunk(entry.key, env, orderId, cutoff, now)));
    for (const chunk of batch) {
      points.push(...chunk.points);
      unavailableChunks += chunk.unavailable;
    }
  }
  points.sort((a, b) => Date.parse(a.created_at) - Date.parse(b.created_at));
  const response = json({ points, unavailableChunks, nextCursor: page.truncated ? page.cursor : null });
  response.headers.set("Cache-Control", "no-store");
  return response;
}
__name(readGpsHistory, "readGpsHistory");
async function readChunk(key, env, orderId, cutoff, now) {
  const object = await env.GPS_BUCKET.get(key);
  const points = [];
  if (!object) return { points, unavailable: 1 };
  try {
    const text = await new Response(object.body.pipeThrough(new DecompressionStream("gzip"))).text();
    for (const line of text.split("\n").filter(Boolean)) {
      const point = JSON.parse(line);
      const time = Date.parse(point.created_at);
      if (point.order_id !== orderId || !Number.isFinite(time) || time < cutoff || time > now || !Number.isFinite(point.lat) || !Number.isFinite(point.lng) || Math.abs(point.lat) > 90 || Math.abs(point.lng) > 180) continue;
      points.push({ lat: point.lat, lng: point.lng, created_at: point.created_at, driver_id: point.driver_id });
    }
    return { points, unavailable: 0 };
  } catch {
    return { points, unavailable: 1 };
  }
}
__name(readChunk, "readChunk");

// src/gps_archives.js
async function listGpsArchives(request, env) {
  const user = await requireUser(request, env);
  const role = await currentRole(user.id, request, env);
  if (!["support", "admin"].includes(role)) throw httpError(403, "Support access required");
  const { cursor } = await readJson(request);
  if (cursor != null && (typeof cursor !== "string" || cursor.length > 4096)) {
    throw httpError(400, "Invalid cursor");
  }
  const page = await env.GPS_BUCKET.list({
    prefix: "orders/",
    limit: 500,
    ...cursor ? { cursor } : {}
  });
  const cutoffDay = new Date(Date.now() - 14 * 864e5).toISOString().slice(0, 10);
  const today = (/* @__PURE__ */ new Date()).toISOString().slice(0, 10);
  const entries = /* @__PURE__ */ new Map();
  for (const object of page.objects) {
    const match = /^orders\/([a-zA-Z0-9_-]{1,128})\/gps\/(\d{4})\/(\d{2})\/(\d{2})\/[^/]+\.jsonl\.gz$/.exec(object.key);
    if (!match) continue;
    const [, orderId, year, month, day] = match;
    const date = `${year}-${month}-${day}`;
    if (date < cutoffDay || date > today) continue;
    const entry = entries.get(orderId) ?? { orderId, firstDay: date, lastDay: date, chunks: 0 };
    entry.firstDay = entry.firstDay < date ? entry.firstDay : date;
    entry.lastDay = entry.lastDay > date ? entry.lastDay : date;
    entry.chunks++;
    entries.set(orderId, entry);
  }
  const allowed = /* @__PURE__ */ new Set();
  const ids = [...entries.keys()];
  for (let offset = 0; offset < ids.length; offset += 50) {
    const batch = ids.slice(offset, offset + 50);
    const rows = await restRows(`orders?select=id&id=in.(${batch.join(",")})&limit=50`, request, env);
    for (const row of rows) allowed.add(row.id);
  }
  const response = json({
    archives: [...entries.values()].filter((entry) => allowed.has(entry.orderId)),
    nextCursor: page.truncated ? page.cursor : null
  });
  response.headers.set("Cache-Control", "no-store");
  return response;
}
__name(listGpsArchives, "listGpsArchives");

// src/gps_scheduler.js
async function runGpsHistoryFlush(env) {
  const url = `${requiredEnv(env, "SUPABASE_URL")}/functions/v1/flush-gps-history`;
  const secret = requiredSecret(env.GPS_INGEST_SECRET, "GPS_INGEST_SECRET");
  const response = await fetch(url, {
    method: "POST",
    signal: AbortSignal.timeout(6e4),
    headers: { "content-type": "application/json", "x-gps-ingest-secret": secret },
    body: "{}"
  });
  if (!response.ok) throw new Error(`GPS archive failed (HTTP ${response.status})`);
  const result = await response.json();
  if (result.ok !== true) throw new Error("GPS archive failed: invalid acknowledgement");
  console.info("[GpsArchiveCron]", JSON.stringify(result));
  return result;
}
__name(runGpsHistoryFlush, "runGpsHistoryFlush");

// src/tickets.js
async function signTicket(payload, secret) {
  requiredSecret(secret, "SIGNING_SECRET");
  const encoded = base64UrlEncode(encoder.encode(JSON.stringify(payload)));
  const signature = await hmac(encoded, secret);
  return { payload: encoded, signature };
}
__name(signTicket, "signTicket");
async function verifyTicket(url, secret, expectedAction) {
  const payload = url.searchParams.get("payload");
  const signature = url.searchParams.get("signature");
  if (!payload || !signature) throw httpError(401, "Missing ticket");
  const expected = await hmac(
    payload,
    requiredSecret(secret, "SIGNING_SECRET")
  );
  if (!safeStringEqual(signature, expected)) {
    throw httpError(401, "Invalid ticket");
  }
  let decoded;
  try {
    decoded = JSON.parse(new TextDecoder().decode(base64UrlDecode(payload)));
  } catch (_) {
    throw httpError(401, "Malformed ticket");
  }
  if (decoded.action !== expectedAction || decoded.exp < unixSeconds()) {
    throw httpError(401, "Expired or invalid ticket");
  }
  return decoded;
}
__name(verifyTicket, "verifyTicket");
function ticketUrl(requestUrl, path, ticket) {
  const url = new URL(path, requestUrl);
  url.searchParams.set("payload", ticket.payload);
  url.searchParams.set("signature", ticket.signature);
  return url.toString();
}
__name(ticketUrl, "ticketUrl");
function unixSeconds() {
  return Math.floor(Date.now() / 1e3);
}
__name(unixSeconds, "unixSeconds");
async function hmac(value, secret) {
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"]
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    encoder.encode(value)
  );
  return base64UrlEncode(new Uint8Array(signature));
}
__name(hmac, "hmac");
function base64UrlEncode(bytes) {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}
__name(base64UrlEncode, "base64UrlEncode");
function base64UrlDecode(value) {
  const base64 = value.replaceAll("-", "+").replaceAll("_", "/").padEnd(Math.ceil(value.length / 4) * 4, "=");
  const binary = atob(base64);
  return Uint8Array.from(binary, (character) => character.charCodeAt(0));
}
__name(base64UrlDecode, "base64UrlDecode");

// src/media.js
var mediaBucketAlias = "media";
var maximumTicketSeconds = 3600;
var photoSetOptions = [
  { flag: "separatePickupPhoto", stage: "pickup", status: "picking_up" },
  { flag: "separateDeliveryPhoto", stage: "delivery", status: "delivering" },
  { flag: "separateReturnPhoto", stage: "return", status: "returning" },
  { flag: "separateReturnSignature", stage: "return_signature", status: "returning" }
];
var purposePolicy = {
  order_cargo: { maxBytes: 8 * 1024 * 1024, prefix: "order-cargo" },
  delivery_proof: { maxBytes: 5 * 1024 * 1024, prefix: "delivery-proofs" },
  risk_evidence: { maxBytes: 5 * 1024 * 1024, prefix: "risk-evidence" },
  driver_kyc: { maxBytes: 8 * 1024 * 1024, prefix: "driver-kyc" },
  driver_profile_change: {
    maxBytes: 8 * 1024 * 1024,
    prefix: "driver-profile-changes"
  },
  avatar: { maxBytes: 5 * 1024 * 1024, prefix: "avatars" }
};
async function createUploadTicket(request, env) {
  const user = await requireUser(request, env);
  const body = await readJson(request);
  const policy = purposePolicy[body.purpose];
  if (!policy) throw httpError(400, "Unsupported media purpose");
  if (!Number.isInteger(body.size) || body.size <= 0 || body.size > policy.maxBytes) {
    throw httpError(413, "File is empty or exceeds the permitted size");
  }
  const extension = validatedExtension(body.extension, body.contentType);
  const photoSet = photoSetFor(body);
  await authorizeUpload(user.id, body, photoSet, request, env);
  const key = objectKeyFor(user.id, body, policy.prefix, extension, photoSet);
  const ticket = await signTicket(
    {
      action: "upload",
      bucket: mediaBucketAlias,
      key,
      contentType: body.contentType,
      maxBytes: policy.maxBytes,
      subject: user.id,
      ...photoSet ? { createOnly: true } : {},
      exp: unixSeconds() + 10 * 60
    },
    env.SIGNING_SECRET
  );
  return json({
    objectUri: objectUri(mediaBucketAlias, key),
    uploadUrl: ticketUrl(request.url, "/v1/ticket/upload", ticket),
    expiresIn: 600
  });
}
__name(createUploadTicket, "createUploadTicket");
async function uploadWithTicket(request, env, url) {
  const ticket = await verifyTicket(url, env.SIGNING_SECRET, "upload");
  const contentType = request.headers.get("content-type")?.split(";")[0].trim();
  if (contentType !== ticket.contentType) {
    throw httpError(400, "Content-Type does not match upload ticket");
  }
  const bytes = await request.arrayBuffer();
  if (bytes.byteLength === 0 || bytes.byteLength > ticket.maxBytes) {
    throw httpError(413, "File is empty or too large");
  }
  const object = await env.MEDIA_BUCKET.put(ticket.key, bytes, {
    httpMetadata: { contentType },
    customMetadata: { owner: ticket.subject },
    ...ticket.createOnly ? { onlyIf: new Headers({ "If-None-Match": "*" }) } : {}
  });
  if (ticket.createOnly && !object) throw httpError(409, "Proof photo already uploaded");
  return json({ objectUri: objectUri(mediaBucketAlias, ticket.key) }, 201);
}
__name(uploadWithTicket, "uploadWithTicket");
async function createDownloadTicket(request, env) {
  const user = await requireUser(request, env);
  const body = await readJson(request);
  const parsed = parseObjectUri(body.objectUri);
  if (parsed.bucket !== mediaBucketAlias) {
    throw httpError(400, "Unsupported object bucket");
  }
  await authorizeRead(user.id, parsed.key, body.objectUri, request, env);
  const requestedSeconds = Number(body.expiresIn ?? 600);
  const expiresIn = Math.min(
    maximumTicketSeconds,
    Math.max(
      60,
      Number.isFinite(requestedSeconds) ? requestedSeconds : 600
    )
  );
  const ticket = await signTicket(
    {
      action: "download",
      bucket: mediaBucketAlias,
      key: parsed.key,
      subject: user.id,
      exp: unixSeconds() + expiresIn
    },
    env.SIGNING_SECRET
  );
  return json({
    downloadUrl: ticketUrl(request.url, "/v1/ticket/download", ticket),
    expiresIn
  });
}
__name(createDownloadTicket, "createDownloadTicket");
async function downloadWithTicket(env, url) {
  const ticket = await verifyTicket(url, env.SIGNING_SECRET, "download");
  const object = await env.MEDIA_BUCKET.get(ticket.key);
  if (!object) throw httpError(404, "Object not found");
  const headers = new Headers();
  object.writeHttpMetadata(headers);
  headers.set("etag", object.httpEtag);
  headers.set("cache-control", "private, max-age=300");
  headers.set("x-content-type-options", "nosniff");
  return new Response(object.body, { headers });
}
__name(downloadWithTicket, "downloadWithTicket");
async function deleteOwnedObject(request, env) {
  const user = await requireUser(request, env);
  const body = await readJson(request);
  const parsed = parseObjectUri(body.objectUri);
  if (parsed.bucket !== mediaBucketAlias) {
    throw httpError(400, "Unsupported object bucket");
  }
  const object = await env.MEDIA_BUCKET.head(parsed.key);
  if (!object) return json({ deleted: true });
  if (object.customMetadata?.owner !== user.id) {
    throw httpError(403, "Only the owner can delete this object");
  }
  await env.MEDIA_BUCKET.delete(parsed.key);
  return json({ deleted: true });
}
__name(deleteOwnedObject, "deleteOwnedObject");
async function promoteAvatar(request, env) {
  requireInternalRequest(request, env);
  const body = await readJson(request);
  const source = parseObjectUri(body.sourceObjectUri);
  const sourceParts = source.key.split("/");
  const userId = safeSegment(sourceParts[1]);
  const requiredPrefix = `users/${userId}/driver-profile-changes/`;
  if (source.bucket !== mediaBucketAlias || sourceParts[0] !== "users" || !source.key.startsWith(requiredPrefix) || !source.key.includes("/avatar/")) {
    throw httpError(400, "Invalid avatar draft object");
  }
  const object = await env.MEDIA_BUCKET.get(source.key);
  if (!object) throw httpError(404, "Avatar draft not found");
  const extension = source.key.split(".").at(-1)?.toLowerCase();
  if (!["jpg", "png", "webp"].includes(extension)) {
    throw httpError(400, "Invalid avatar extension");
  }
  const destination = `users/${userId}/avatars/${Date.now()}_${crypto.randomUUID()}.` + extension;
  await env.MEDIA_BUCKET.put(destination, object.body, {
    httpMetadata: object.httpMetadata,
    customMetadata: { owner: userId, promotedFrom: source.key }
  });
  return json({
    objectUri: objectUri(mediaBucketAlias, destination),
    sourceObjectUri: body.sourceObjectUri
  });
}
__name(promoteAvatar, "promoteAvatar");
async function deleteInternalObject(request, env) {
  requireInternalRequest(request, env);
  const body = await readJson(request);
  const object = parseObjectUri(body.objectUri);
  if (object.bucket !== mediaBucketAlias) {
    throw httpError(400, "Unsupported object bucket");
  }
  await env.MEDIA_BUCKET.delete(object.key);
  return json({ deleted: true });
}
__name(deleteInternalObject, "deleteInternalObject");
function photoSetFor(body) {
  let photoSet;
  for (const option of photoSetOptions) {
    if (body[option.flag] === void 0) continue;
    if (body[option.flag] !== true || body.purpose !== "delivery_proof" || body.stage !== option.stage) {
      throw httpError(400, "Separate photo requires matching proof stage");
    }
    photoSet = option;
  }
  return photoSet;
}
__name(photoSetFor, "photoSetFor");
async function authorizeUpload(userId, body, photoSet, request, env) {
  if (body.purpose === "delivery_proof") {
    if (!body.contextId || !["pickup", "delivery", "return", "return_signature"].includes(body.stage)) {
      throw httpError(400, "Delivery proof requires order and stage");
    }
    if (body.stage === "return_signature" && !photoSet) {
      throw httpError(400, "Signature requires a separate immutable object");
    }
    await requireRestRow(
      `orders?id=eq.${encodeURIComponent(body.contextId)}&driver_id=eq.${encodeURIComponent(userId)}&select=id` + (photoSet ? `&status=eq.${photoSet.status}` : ""),
      request,
      env
    );
  }
  if (body.purpose === "risk_evidence") {
    if (!body.contextId || !body.groupId) {
      throw httpError(400, "Risk evidence requires order and report identifiers");
    }
    await requireRestRow(
      `orders?id=eq.${encodeURIComponent(body.contextId)}&select=id`,
      request,
      env
    );
  }
}
__name(authorizeUpload, "authorizeUpload");
async function authorizeRead(userId, key, objectReference, request, env) {
  if (key.startsWith(`users/${userId}/`)) return;
  if (key.includes("/avatars/")) return;
  const role = await currentRole(userId, request, env);
  if (role === "admin" || role === "support") return;
  if (key.includes("/delivery-proofs/")) {
    await requireRestRow(
      `order_delivery_proofs?storage_path=eq.${encodeURIComponent(objectReference)}&select=id`,
      request,
      env
    );
    return;
  }
  if (key.includes("/risk-evidence/")) {
    await requireRestRow(
      `risk_report_evidence?evidence_type=eq.photo&storage_path=eq.${encodeURIComponent(objectReference)}&select=id`,
      request,
      env
    );
    return;
  }
  if (key.includes("/order-cargo/")) {
    await requireRestRow(
      `orders?item_image_url=eq.${encodeURIComponent(objectReference)}&select=id`,
      request,
      env
    );
    return;
  }
  throw httpError(403, "Object is not available to this user");
}
__name(authorizeRead, "authorizeRead");
function objectKeyFor(userId, body, prefix, extension, photoSet) {
  const randomName = `${Date.now()}_${crypto.randomUUID()}.${extension}`;
  if (body.purpose === "delivery_proof") {
    const proofName = photoSet ? `photos/${randomName}` : "proof";
    return `orders/${safeSegment(body.contextId)}/${prefix}/${safeSegment(body.stage)}/${proofName}`;
  }
  if (body.purpose === "risk_evidence") {
    return `orders/${safeSegment(body.contextId)}/${prefix}/${safeSegment(body.groupId)}/${randomName}`;
  }
  const context = body.contextId ? `/${safeSegment(body.contextId)}` : "";
  const stage = body.stage ? `/${safeSegment(body.stage)}` : "";
  return `users/${userId}/${prefix}${context}${stage}/${randomName}`;
}
__name(objectKeyFor, "objectKeyFor");
function validatedExtension(extension, contentType) {
  const allowed = {
    "image/jpeg": ["jpg", "jpeg"],
    "image/png": ["png"],
    "image/webp": ["webp"]
  };
  const normalized = String(extension ?? "").toLowerCase().replace(/^\./, "");
  if (!allowed[contentType]?.includes(normalized)) {
    throw httpError(400, "Unsupported image type or extension");
  }
  return normalized === "jpeg" ? "jpg" : normalized;
}
__name(validatedExtension, "validatedExtension");
function requireInternalRequest(request, env) {
  const provided = request.headers.get("x-r2-internal-secret");
  const expected = requiredSecret(env.R2_INTERNAL_SECRET, "R2_INTERNAL_SECRET");
  if (!provided || !safeStringEqual(provided, expected)) {
    throw httpError(401, "Invalid internal secret");
  }
}
__name(requireInternalRequest, "requireInternalRequest");

// src/index.js
var index_default = {
  async scheduled(_controller, env, _ctx) {
    await runGpsHistoryFlush(env);
  },
  async fetch(request, env) {
    const origin = request.headers.get("origin");
    const cors = corsHeaders(origin, env.ALLOWED_ORIGINS);
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: cors });
    }
    try {
      const url = new URL(request.url);
      const response = await route(request, env, url);
      appendHeaders(response.headers, cors);
      return response;
    } catch (error) {
      const status = Number.isInteger(error?.status) ? error.status : 500;
      const message = status >= 500 ? "Internal server error" : error.message;
      const response = json({ error: message }, status);
      appendHeaders(response.headers, cors);
      return response;
    }
  }
};
async function route(request, env, url) {
  const key = `${request.method} ${url.pathname}`;
  switch (key) {
    case "GET /health":
      return json({ ok: true });
    case "POST /v1/media/upload-ticket":
      return createUploadTicket(request, env);
    case "PUT /v1/ticket/upload":
      return uploadWithTicket(request, env, url);
    case "POST /v1/media/download-ticket":
      return createDownloadTicket(request, env);
    case "GET /v1/ticket/download":
      return downloadWithTicket(env, url);
    case "POST /v1/media/delete":
      return deleteOwnedObject(request, env);
    case "POST /v1/gps/chunks":
      return storeGpsChunk(request, env);
    case "POST /v1/gps/history":
      return readGpsHistory(request, env);
    case "POST /v1/gps/archives":
      return listGpsArchives(request, env);
    case "POST /v1/internal/promote-avatar":
      return promoteAvatar(request, env);
    case "POST /v1/internal/delete":
      return deleteInternalObject(request, env);
    default:
      return json({ error: "Not found" }, 404);
  }
}
__name(route, "route");
export {
  index_default as default
};
//# sourceMappingURL=index.js.map
