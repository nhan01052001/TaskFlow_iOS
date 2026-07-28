// Shared by chat.ts and classify.ts. Vercel doesn't route files prefixed
// with "_" as endpoints, so this stays a plain helper module.

const GEMINI_URL =
  'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent';

export function configuredKeys(): string[] {
  return [
    process.env.GEMINI_API_KEY,
    process.env.GEMINI_API_KEY_2,
    process.env.GEMINI_API_KEY_3,
  ].filter((key): key is string => !!key);
}

/**
 * Tries each configured key in order. A quota/auth error (429/403) on one
 * key moves on to the next — that's the whole point of having backups: one
 * key hitting its free-tier daily limit shouldn't take the assistant down.
 * Any other error (e.g. 400 bad request) would fail identically on every
 * key, so it's returned immediately instead of burning the rest of the
 * quota pool on a request that can't succeed.
 */
export async function callGemini(body: object): Promise<Response> {
  const keys = configuredKeys();
  let lastResponse: Response | undefined;

  for (const key of keys) {
    const response = await fetch(GEMINI_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-goog-api-key': key,
      },
      body: JSON.stringify(body),
    });

    if (response.ok) return response;
    if (response.status !== 429 && response.status !== 403) return response;
    lastResponse = response;
  }

  if (!lastResponse) {
    throw new Error('No Gemini API key configured');
  }
  return lastResponse;
}
