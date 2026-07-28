# TaskFlow Gemini Proxy

Minimal serverless proxy so the iOS app never holds the real Gemini API key.
The app sends `{"prompt": "..."}` + a shared secret header; this function
calls Gemini server-side and returns `{"text": "..."}`.

## Deploy

```bash
cd gemini-proxy
npx vercel link      # first time: creates/links a Vercel project
npx vercel env add GEMINI_API_KEY production      # paste your Gemini key
npx vercel env add APP_SHARED_SECRET production   # paste a random string you invent
npx vercel deploy --prod
```

### Backup keys (optional)

`GEMINI_API_KEY_2` and `GEMINI_API_KEY_3` are optional extra keys. If the
primary key hits a quota/auth error (429/403 — e.g. a free-tier daily
limit), the proxy automatically retries the same request with the next
configured key before giving up. Useful for juggling multiple free-tier
test keys; not needed once you're on a real paid key.

```bash
npx vercel env add GEMINI_API_KEY_2 production
npx vercel env add GEMINI_API_KEY_3 production
```

Generate a random shared secret, e.g.:

```bash
openssl rand -hex 32
```

## Endpoint

```
POST https://<your-project>.vercel.app/api/chat
Headers: Content-Type: application/json, X-App-Secret: <APP_SHARED_SECRET>
Body: {"prompt": "..."}
Response: {"text": "..."}
```

## After deploying

Update the iOS app's `Config/Secrets.xcconfig` with:

```
GEMINI_PROXY_URL = https:/$()/<your-project>.vercel.app/api/chat
GEMINI_PROXY_SECRET = <the same APP_SHARED_SECRET you set above>
```

(The `$()`-split above is only needed if xcconfig ever complains about `//`
starting a comment — otherwise a plain `https://...` value is fine.)

The real Gemini key now lives only in this Vercel project's environment
variables — never in the iOS app or in git.
