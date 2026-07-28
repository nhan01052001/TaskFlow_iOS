import type { IncomingMessage, ServerResponse } from 'http';

const GEMINI_URL =
  'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent';

function readBody(req: IncomingMessage): Promise<string> {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => { raw += chunk; });
    req.on('end', () => resolve(raw));
    req.on('error', reject);
  });
}

export default async function handler(req: IncomingMessage, res: ServerResponse) {
  if (req.method !== 'POST') {
    res.writeHead(405).end('Method Not Allowed');
    return;
  }

  const appSecret = process.env.APP_SHARED_SECRET;
  if (appSecret && req.headers['x-app-secret'] !== appSecret) {
    res.writeHead(401).end('Unauthorized');
    return;
  }

  const geminiKey = process.env.GEMINI_API_KEY;
  if (!geminiKey) {
    res.writeHead(500).end('Server not configured');
    return;
  }

  let body: { prompt?: string };
  try {
    body = JSON.parse(await readBody(req));
  } catch {
    res.writeHead(400).end('Invalid JSON body');
    return;
  }

  const prompt = body.prompt?.trim();
  if (!prompt) {
    res.writeHead(400).end('Missing "prompt"');
    return;
  }
  if (prompt.length > 4000) {
    res.writeHead(413).end('Prompt too long');
    return;
  }

  const upstream = await fetch(GEMINI_URL, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'X-goog-api-key': geminiKey,
    },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
    }),
  });

  if (!upstream.ok) {
    const errorText = await upstream.text();
    console.error('Gemini upstream error', upstream.status, errorText);
    res.writeHead(502).end('Upstream error');
    return;
  }

  const data = await upstream.json();
  const text: string | undefined = data?.candidates?.[0]?.content?.parts?.[0]?.text;

  if (!text) {
    res.writeHead(502).end('No response from model');
    return;
  }

  res.writeHead(200, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({ text }));
}
