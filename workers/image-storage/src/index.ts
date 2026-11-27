import { createRemoteJWKSet, errors, jwtVerify } from 'jose';

interface Env {
  MYNOTES_MEDIA: R2Bucket;
  FIREBASE_PROJECT_ID: string;
}

const firebaseJwks = createRemoteJWKSet(
  new URL(
    'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com',
  ),
);
const maxImageSize = 10 * 1024 * 1024;
const contentTypeExtensions: Record<string, string> = {
  'image/bmp': 'bmp',
  'image/gif': 'gif',
  'image/heic': 'heic',
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
};

function corsHeaders(): Headers {
  return new Headers({
    'Access-Control-Allow-Headers': 'Authorization, Content-Type',
    'Access-Control-Allow-Methods': 'GET, POST, DELETE, OPTIONS',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Max-Age': '86400',
  });
}

function respond(response: Response): Response {
  const headers = new Headers(response.headers);
  for (const [name, value] of corsHeaders()) {
    headers.set(name, value);
  }
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
}

function jsonResponse(body: Record<string, string>, status = 200): Response {
  return respond(Response.json(body, { status }));
}

async function authenticatedUserId(
  request: Request,
  projectId: string,
): Promise<string | null> {
  const authorization = request.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) {
    return null;
  }

  try {
    const { payload } = await jwtVerify(
      authorization.slice('Bearer '.length),
      firebaseJwks,
      {
        algorithms: ['RS256'],
        audience: projectId,
        issuer: `https://securetoken.google.com/${projectId}`,
      },
    );
    return typeof payload.sub === 'string' && payload.sub.length > 0
      ? payload.sub
      : null;
  } catch (error) {
    if (error instanceof errors.JOSEError) {
      return null;
    }
    throw error;
  }
}

function objectKey(request: Request): string | null {
  const pathname = new URL(request.url).pathname;
  if (!pathname.startsWith('/images/')) {
    return null;
  }
  try {
    const key = decodeURIComponent(pathname.slice('/images/'.length));
    if (!key.startsWith('notes/') || key.split('/').includes('..')) {
      return null;
    }
    return key;
  } catch {
    return null;
  }
}

async function readImage(request: Request): Promise<Uint8Array | null> {
  const reader = request.body?.getReader();
  if (!reader) {
    return null;
  }

  const chunks: Uint8Array[] = [];
  let totalSize = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) {
      break;
    }
    totalSize += value.byteLength;
    if (totalSize > maxImageSize) {
      await reader.cancel();
      return null;
    }
    chunks.push(value);
  }

  if (totalSize === 0) {
    return null;
  }
  const bytes = new Uint8Array(totalSize);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return bytes;
}

async function handleRequest(request: Request, env: Env): Promise<Response> {
  if (request.method === 'OPTIONS') {
    return respond(new Response(null, { status: 204 }));
  }

  const url = new URL(request.url);
  if (request.method === 'POST' && url.pathname === '/images') {
    const userId = await authenticatedUserId(request, env.FIREBASE_PROJECT_ID);
    if (userId === null) {
      return jsonResponse({ error: 'Authentication required.' }, 401);
    }

    const noteId = url.searchParams.get('noteId');
    if (!noteId || !/^[A-Za-z0-9_-]{1,128}$/.test(noteId)) {
      return jsonResponse({ error: 'Invalid note ID.' }, 400);
    }

    const contentType = (request.headers.get('Content-Type') ?? '')
      .split(';', 1)[0]
      .trim()
      .toLowerCase();
    const extension = contentTypeExtensions[contentType];
    if (!extension) {
      return jsonResponse({ error: 'Unsupported image type.' }, 415);
    }

    const declaredSize = Number(request.headers.get('Content-Length') ?? 0);
    if (declaredSize > maxImageSize) {
      return jsonResponse({ error: 'Image exceeds the 10 MB limit.' }, 413);
    }
    const bytes = await readImage(request);
    if (bytes === null) {
      return jsonResponse({ error: 'Invalid image size.' }, 413);
    }

    const key = `notes/${userId}/${noteId}/${crypto.randomUUID()}.${extension}`;
    await env.MYNOTES_MEDIA.put(key, bytes, {
      httpMetadata: { contentType },
    });

    return jsonResponse(
      { url: new URL(`/images/${key}`, request.url).toString() },
      201,
    );
  }

  const key = objectKey(request);
  if (key !== null && request.method === 'GET') {
    const object = await env.MYNOTES_MEDIA.get(key);
    if (object === null) {
      return respond(new Response('Not found.', { status: 404 }));
    }
    return respond(
      new Response(object.body, {
        headers: {
          'Cache-Control': 'public, max-age=31536000, immutable',
          'Content-Type':
            object.httpMetadata?.contentType ?? 'application/octet-stream',
          'Content-Security-Policy': "default-src 'none'; sandbox",
          ETag: object.httpEtag,
          'X-Content-Type-Options': 'nosniff',
        },
      }),
    );
  }

  if (key !== null && request.method === 'DELETE') {
    const userId = await authenticatedUserId(request, env.FIREBASE_PROJECT_ID);
    if (userId === null) {
      return jsonResponse({ error: 'Authentication required.' }, 401);
    }
    if (!key.startsWith(`notes/${userId}/`)) {
      return jsonResponse(
        { error: 'Not authorized to delete this image.' },
        403,
      );
    }
    await env.MYNOTES_MEDIA.delete(key);
    return respond(new Response(null, { status: 204 }));
  }

  return jsonResponse({ error: 'Not found.' }, 404);
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    try {
      return await handleRequest(request, env);
    } catch (error) {
      console.error('Image storage request failed:', error);
      return jsonResponse({ error: 'Image storage request failed.' }, 500);
    }
  },
};
