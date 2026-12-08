import { createRemoteJWKSet, jwtVerify } from "npm:jose@6.1.3";

const firebaseProject = "pedaltrack-f872a";
const issuer = `https://securetoken.google.com/${firebaseProject}`;
const keys = createRemoteJWKSet(new URL(
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
));
const bucket = "pedaltrack-photos";
const maxBytes = 5 * 1024 * 1024;

async function readImage(request: Request): Promise<Uint8Array<ArrayBuffer> | null> {
  const reader = request.body?.getReader();
  if (!reader) return null;
  const chunks: Uint8Array[] = [];
  let size = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.length;
      if (size > maxBytes) {
        await reader.cancel();
        return null;
      }
      chunks.push(value);
    }
  } finally {
    reader.releaseLock();
  }

  const image = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    image.set(chunk, offset);
    offset += chunk.length;
  }
  return image;
}

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "Use POST." }, { status: 405 });
  }

  const token = request.headers.get("authorization")?.match(/^Bearer (\S+)$/i)?.[1];
  let uid: string;
  try {
    if (!token) throw new Error("Missing Firebase token");
    const { payload } = await jwtVerify(token, keys, {
      issuer,
      audience: firebaseProject,
      algorithms: ["RS256"],
      requiredClaims: ["sub", "iat", "exp", "auth_time"],
    });
    if (!payload.sub || payload.sub.length > 128 ||
        !/^[A-Za-z0-9_-]+$/.test(payload.sub) ||
        typeof payload.auth_time !== "number" ||
        payload.auth_time > Math.floor(Date.now() / 1000)) {
      throw new Error("Invalid Firebase identity");
    }
    uid = payload.sub;
  } catch {
    return Response.json({ error: "Firebase sign-in required." }, { status: 401 });
  }

  const repairId = new URL(request.url).searchParams.get("repairId");
  if (repairId !== null && !/^[A-Za-z0-9_-]{1,128}$/.test(repairId)) {
    return Response.json({ error: "Invalid repair ID." }, { status: 400 });
  }
  const image = await readImage(request);
  if (!image) {
    return Response.json({ error: "Choose an image up to 5 MB." }, { status: 413 });
  }
  const png = [137, 80, 78, 71, 13, 10, 26, 10].every(
    (byte, index) => image[index] === byte,
  );
  const jpeg = [255, 216, 255].every((byte, index) => image[index] === byte);
  if (!png && !jpeg) {
    return Response.json({ error: "Choose a JPEG or PNG image." }, { status: 415 });
  }

  const base = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!base || !serviceKey) {
    return Response.json({ error: "Storage unavailable." }, { status: 503 });
  }
  const folder = repairId === null ? "profile" : `repairs/${repairId}`;
  const path = `users/${uid}/${folder}/${crypto.randomUUID()}.${png ? "png" : "jpg"}`;
  const result = await fetch(`${base}/storage/v1/object/${bucket}/${path}`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${serviceKey}`,
      apikey: serviceKey,
      "Content-Type": png ? "image/png" : "image/jpeg",
    },
    body: image,
  });
  if (!result.ok) {
    console.error("Storage upload failed", result.status);
    return Response.json({ error: "Could not upload photo." }, { status: 502 });
  }

  return Response.json({
    url: `${base}/storage/v1/object/public/${bucket}/${path}`,
  }, { status: 201 });
});
