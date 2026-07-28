import type { IncomingMessage, ServerResponse } from 'http';

const GEMINI_URL =
  'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent';

const VALID_INTENTS = [
  'create_task', 'create_spending', 'query_tasks', 'query_spending', 'advice', 'unknown',
];

// Deliberately narrow: this endpoint only labels the message so the app's
// own Swift handlers can execute — it never extracts amounts, dates, or any
// other data itself (that stays with the app's existing local extractors).
const SYSTEM_INSTRUCTION = `Classify the user's message into exactly one of these intents for a personal task/spending app called TaskFlow. The message may be in Vietnamese or English, and may contain typos or unusual phrasing.

- create_task: user wants to create/add a new task or reminder
- create_spending: user wants to log/record a new spending/expense entry (must clearly be trying to log a transaction, not just mention money or a spending-related word)
- query_tasks: user is asking about their existing tasks (list, status, what's pending/overdue, etc.)
- query_spending: user is asking for a specific fact/number about their spending (how much, which day/category was highest, totals, etc.) — NOT asking for advice or analysis
- advice: user wants analysis, insight, or advice/recommendations about their spending or tasks (e.g. "how can I save more", "analyze my spending")
- unknown: anything else — general conversation, unrelated questions, or requests this app can't fulfill

Reply with ONLY the intent label, nothing else — no punctuation, no explanation, no markdown.`;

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
  if (prompt.length > 2000) {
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
      systemInstruction: { parts: [{ text: SYSTEM_INSTRUCTION }] },
      contents: [{ parts: [{ text: prompt }] }],
      // gemini-flash-latest has "thinking" on by default, which consumes
      // maxOutputTokens on internal reasoning before ever emitting the
      // label — with too small a budget that silently starves the real
      // answer to empty. Give it enough room for both.
      generationConfig: { temperature: 0, maxOutputTokens: 200 },
    }),
  });

  if (!upstream.ok) {
    const errorText = await upstream.text();
    console.error('Gemini upstream error', upstream.status, errorText);
    res.writeHead(502).end('Upstream error');
    return;
  }

  const data = await upstream.json();
  const raw: string | undefined = data?.candidates?.[0]?.content?.parts?.[0]?.text;
  const cleaned = raw?.trim().toLowerCase().replace(/[^a-z_]/g, '');
  const intent = cleaned && VALID_INTENTS.includes(cleaned) ? cleaned : 'unknown';

  res.writeHead(200, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({ intent }));
}
