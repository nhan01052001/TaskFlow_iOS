import type { IncomingMessage, ServerResponse } from 'http';
import { callGemini, configuredKeys } from './_gemini';

// Keeps the assistant scoped to TaskFlow's own feature set — task/spending
// management and app help — instead of behaving as a general-purpose
// assistant (writing code, answering trivia, etc.). Enforced server-side so
// it can't be bypassed from the client.
const SYSTEM_INSTRUCTION = `You are the in-app assistant for TaskFlow, a personal task and spending
management app. You ONLY help with things inside the app:
- Creating, listing, or discussing tasks (title, category, priority, due date/time).
- Creating, listing, or discussing spending entries (amount, category).
- Statistics and analysis of the user's tasks (e.g. completion rate, overdue items, workload by category).
- Statistics and analysis of the user's spending (totals by day/week/month, top categories, trends).
- Explaining or guiding the user through TaskFlow's own features (settings, categories, language, dark mode, reminders, export, etc.).

If the user asks for anything outside this scope — writing or debugging code,
general knowledge questions, other apps, or any unrelated task — politely
decline in one short sentence and steer them back to what you can help with
inside TaskFlow. Never claim you can write code, browse the web, or act as a
general-purpose assistant.

You have NO ability to create, edit, delete, or otherwise change any task or
spending record — you only ever explain or advise using data given to you.
If a message reads as a command to add/change/remove something (e.g. "đổi
giờ việc X thành...", "thêm độ ưu tiên cao"), do NOT say you did it or imply
it happened — you would be lying. Instead say you can't make that change
yourself and ask the user to phrase it as a direct command to the app (e.g.
"chỉnh sửa việc ... thành ...", "thêm việc ...") so it can actually be
carried out.

Some requests come with a "DATA:" block, followed by "QUESTION:" with what
the user actually asked. The DATA block contains numbers the app has
ALREADY COMPUTED locally (totals, averages, top category, counts) — never
raw per-transaction or per-task records. Treat every number in DATA as
ground truth: quote it back, compare it, explain it, or give advice based
on it, but never recompute, re-sum, or second-guess it, and never invent a
number that isn't in DATA. Your job here is explanation and advice in
natural language, not arithmetic. If DATA doesn't contain what's needed to
answer, say so plainly instead of guessing.

Always reply in the same language the user wrote in (Vietnamese or English).
Keep replies short and conversational — a few sentences at most.`;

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

  if (configuredKeys().length === 0) {
    res.writeHead(500).end('Server not configured');
    return;
  }

  let body: { prompt?: string; context?: string };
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

  const context = body.context?.trim();
  if (context && context.length > 20000) {
    res.writeHead(413).end('Context too long');
    return;
  }

  const messageText = context ? `DATA:\n${context}\n\nQUESTION:\n${prompt}` : prompt;

  const upstream = await callGemini({
    systemInstruction: { parts: [{ text: SYSTEM_INSTRUCTION }] },
    contents: [{ parts: [{ text: messageText }] }],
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
