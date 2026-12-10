const API = 'https://api.cloudconvert.com/v2';
const JWKS_URL = 'https://firebaseappcheck.googleapis.com/v1/jwks';
const MAX_FILE_SIZE = 20 * 1024 * 1024;
const CONVERSIONS = new Set([
  'pdf:docx', 'pdf:xlsx', 'pdf:pptx', 'pdf:rtf',
  'docx:pdf', 'doc:pdf', 'xlsx:pdf', 'xls:pdf',
  'pptx:pdf', 'ppt:pdf', 'rtf:pdf',
]);

let jwksCache;
let jwksExpiresAt = 0;

export default {
  async fetch(request, env) {
    try {
      if (!env.CLOUDCONVERT_API_KEY || !env.APP_CHECK_PROJECT_NUMBER || !env.ALLOWED_APP_ID) {
        return json({ error: 'FAILED' }, 500);
      }
      if (!await verifyAppCheck(request.headers.get('X-Firebase-AppCheck'), env)) {
        return json({ error: 'UNAUTHENTICATED' }, 401);
      }

      const url = new URL(request.url);
      if (request.method === 'POST' && url.pathname === '/job') {
        return await createJob(request, env);
      }
      const match = /^\/job\/([\w-]+)$/.exec(url.pathname);
      if (!match) return json({ error: 'NOT_FOUND' }, 404);
      if (request.method === 'GET') return await getJob(match[1], env);
      if (request.method === 'DELETE') return await deleteJob(match[1], env);
      return json({ error: 'NOT_FOUND' }, 404);
    } catch (error) {
      if (error?.name === 'TimeoutError' || error?.name === 'AbortError') {
        return json({ error: 'TIMEOUT' }, 504);
      }
      return json({ error: 'FAILED' }, 502);
    }
  },
};

async function createJob(request, env) {
  let input;
  try { input = await request.json(); } catch (_) { return json({ error: 'UNSUPPORTED' }, 400); }
  const { inputFormat, outputFormat, fileName, fileSize } = input ?? {};
  if (!CONVERSIONS.has(`${inputFormat}:${outputFormat}`)) return json({ error: 'UNSUPPORTED' }, 400);
  if (!Number.isSafeInteger(fileSize) || fileSize < 1 || fileSize > MAX_FILE_SIZE) {
    return json({ error: 'TOO_LARGE' }, 413);
  }
  if (typeof fileName !== 'string' || !fileName.trim() || fileName.length > 255) {
    return json({ error: 'UNSUPPORTED' }, 400);
  }

  const response = await cloudConvert('/jobs', env, {
    method: 'POST',
    body: JSON.stringify({
      tasks: {
        'import-file': { operation: 'import/upload', filename: fileName },
        'convert-file': {
          operation: 'convert', input: 'import-file', input_format: inputFormat,
          output_format: outputFormat,
        },
        'export-file': { operation: 'export/url', input: 'convert-file' },
      },
    }),
  });
  if (!response.ok) return mapCloudError(response.status);
  const payload = await response.json();
  const job = payload?.data;
  const form = job?.tasks?.find((task) => task.name === 'import-file')?.result?.form;
  if (!job?.id || typeof form?.url !== 'string' || !form.parameters || typeof form.parameters !== 'object') {
    return json({ error: 'FAILED' }, 502);
  }
  return json({ jobId: job.id, upload: { url: form.url, parameters: form.parameters } });
}

async function getJob(id, env) {
  const response = await cloudConvert(`/jobs/${encodeURIComponent(id)}`, env);
  if (!response.ok) return mapCloudError(response.status);
  const job = (await response.json())?.data;
  if (!job) return json({ error: 'FAILED' }, 502);
  if (job.status === 'error') return json({ status: 'error', error: mapTaskError(job) });
  if (job.status === 'finished') {
    const file = job.tasks?.find((task) => task.name === 'export-file')?.result?.files?.[0];
    if (!file?.url) return json({ status: 'error', error: 'FAILED' });
    return json({ status: 'finished', progress: 100, url: file.url, fileName: file.filename ?? null });
  }
  const conversion = job.tasks?.find((task) => task.name === 'convert-file');
  const hint = Number.isFinite(conversion?.percent) ? conversion.percent : 0;
  return json({ status: job.status, progress: Math.max(0, Math.min(100, hint)) });
}

async function deleteJob(id, env) {
  const response = await cloudConvert(`/jobs/${encodeURIComponent(id)}`, env, { method: 'DELETE' });
  if (!response.ok && response.status !== 404) return mapCloudError(response.status);
  return json({ status: 'deleted' });
}

async function cloudConvert(path, env, options = {}) {
  return fetch(`${API}${path}`, {
    ...options,
    headers: {
      Authorization: `Bearer ${env.CLOUDCONVERT_API_KEY}`,
      'Content-Type': 'application/json',
      ...(options.headers ?? {}),
    },
    signal: AbortSignal.timeout(20000),
  });
}

function mapCloudError(status) {
  if (status === 402 || status === 429) return json({ error: 'QUOTA_EXCEEDED' }, 429);
  if (status === 400 || status === 415 || status === 422) return json({ error: 'UNSUPPORTED' }, 400);
  if (status === 408 || status === 504) return json({ error: 'TIMEOUT' }, 504);
  return json({ error: 'FAILED' }, 502);
}

function mapTaskError(job) {
  const failed = job.tasks?.find((task) => task.status === 'error');
  const code = `${failed?.code ?? ''} ${failed?.message ?? ''}`.toLowerCase();
  if (code.includes('quota') || code.includes('credits')) return 'QUOTA_EXCEEDED';
  if (code.includes('unsupported') || code.includes('format')) return 'UNSUPPORTED';
  if (code.includes('timeout')) return 'TIMEOUT';
  return 'FAILED';
}

async function verifyAppCheck(token, env) {
  try {
    if (!token || !env.APP_CHECK_PROJECT_NUMBER || !env.ALLOWED_APP_ID) return false;
    const parts = token.split('.');
    if (parts.length !== 3) return false;
    const header = decodeJson(parts[0]);
    const claims = decodeJson(parts[1]);
    if (header.alg !== 'RS256' || header.typ !== 'JWT' || typeof header.kid !== 'string') return false;
    const projectNumber = String(env.APP_CHECK_PROJECT_NUMBER);
    const audience = claims.aud;
    if (claims.iss !== `https://firebaseappcheck.googleapis.com/${projectNumber}` ||
        !Array.isArray(audience) || !audience.includes(`projects/${projectNumber}`) ||
        claims.sub !== env.ALLOWED_APP_ID || !Number.isFinite(claims.exp) || claims.exp <= Date.now() / 1000) {
      return false;
    }
    const keys = await firebaseKeys();
    const jwk = keys.keys?.find((key) => key.kid === header.kid && key.kty === 'RSA');
    if (!jwk) return false;
    const key = await crypto.subtle.importKey('jwk', jwk, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
    return crypto.subtle.verify(
      'RSASSA-PKCS1-v1_5', key, base64UrlBytes(parts[2]), new TextEncoder().encode(`${parts[0]}.${parts[1]}`),
    );
  } catch (_) { return false; }
}

async function firebaseKeys() {
  if (!jwksCache || Date.now() >= jwksExpiresAt) {
    const response = await fetch(JWKS_URL, { signal: AbortSignal.timeout(10000) });
    if (!response.ok) throw new Error('JWKS unavailable');
    jwksCache = await response.json();
    const maxAge = Number(/max-age=(\d+)/i.exec(response.headers.get('Cache-Control') ?? '')?.[1] ?? 21600);
    jwksExpiresAt = Date.now() + Math.min(maxAge, 21600) * 1000;
  }
  return jwksCache;
}

function decodeJson(value) {
  return JSON.parse(new TextDecoder().decode(base64UrlBytes(value)));
}

function base64UrlBytes(value) {
  const normalized = value.replace(/-/g, '+').replace(/_/g, '/');
  const binary = atob(normalized.padEnd(Math.ceil(normalized.length / 4) * 4, '='));
  return Uint8Array.from(binary, (character) => character.charCodeAt(0));
}

function json(body, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' } });
}
