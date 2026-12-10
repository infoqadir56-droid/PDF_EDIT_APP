# CloudConvert proxy Worker

The Flutter app sends conversion metadata to this Worker. The selected file is uploaded directly from the app to CloudConvert; the Worker does not receive or store file contents. It keeps the CloudConvert API key in a Cloudflare secret.

## 1. Create a CloudConvert API key

1. Sign in to CloudConvert and open the API dashboard.
2. Create an API v2 key with only the `task.read` and `task.write` scopes.
3. Copy it for the Cloudflare secret step. Never put this key in the Flutter app, an asset, or Git.

## 2. Create the Worker without installing a CLI

1. Create a Cloudflare account and open **Workers & Pages**.
2. Choose **Create application**, then **Create Worker** and deploy the starter Worker.
3. Open the Worker and select **Edit code**.
4. Replace the editor contents with `proxy/worker.js` from this project, then **Deploy**.
5. Open **Settings → Variables and Secrets**.
6. Add the secret `CLOUDCONVERT_API_KEY` and paste the CloudConvert key.
7. Add these text variables:
   - `APP_CHECK_PROJECT_NUMBER`: your Firebase numeric project number.
   - `ALLOWED_APP_ID`: the exact Firebase App ID allowed to call this proxy (for example, your Android app's App ID).
8. Save/deploy the changes and copy the Worker URL, such as `https://your-worker.your-subdomain.workers.dev`.
9. Put that URL in `AppConfig.converterProxyUrl` in the Flutter project.

App Check validation uses Firebase's published JWK endpoint and checks RS256 signature, JWT type, issuer, project audience, expiration, and the configured app ID subject. Keep both Worker variables accurate. The API key is never returned or written to logs by this Worker.

## API

- `POST /job`: JSON body `{ "inputFormat": "pdf", "outputFormat": "docx", "fileName": "input.pdf", "fileSize": 123 }`. Returns `{ "jobId": "…", "upload": { "url": "…", "parameters": { … } } }`.
- `GET /job/<id>`: returns a minimal status/progress response, and the export URL only when finished.
- `DELETE /job/<id>`: deletes the CloudConvert job.

Every endpoint requires `X-Firebase-AppCheck`. Supported format pairs are explicitly whitelisted in `worker.js`; declared inputs over 20 MiB are rejected. The app should also enforce the same size limit on the actual local file before creating a job.

The Worker maps upstream errors to short codes (`QUOTA_EXCEEDED`, `UNSUPPORTED`, `TOO_LARGE`, `FAILED`, `TIMEOUT`) and never returns CloudConvert's raw error body.
