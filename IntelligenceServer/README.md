# M.S Intelligence Core — private pilot

This is a self-hosted application layer around Qwen3 open weights, not a model trained from scratch. No OpenAI API is required. The iPhone's analytics engine still calculates the actual financial figures. The gateway generates explanations from selected report summaries and a short conversation history. It does not store reports or chat history. Model answers are not guaranteed correct.

## Run on your own Windows PC or Linux server

1. Install Ollama from https://ollama.com/download and Python 3.11+.
2. Start Ollama locally (do not expose port 11434 to the internet).
3. Download the model: `ollama pull qwen3:8b`. Choose a smaller compatible model via MS_MODEL if hardware is limited.
4. In the IntelligenceServer directory, generate a random access key using `python -c "import secrets; print(secrets.token_urlsafe(40))"`. Store it privately.
5. Set MS_AI_TOKEN to that key and optionally MS_MODEL to qwen3:8b. In PowerShell, use `$env:MS_AI_TOKEN = 'YOUR_RANDOM_KEY'`. In bash, use `export MS_AI_TOKEN='YOUR_RANDOM_KEY'`.
6. Start `python server.py`. The gateway binds only to 127.0.0.1:8765.
7. For remote iPhone access, configure your trusted TLS reverse proxy to forward only /v1/ask to that local port. A VPN with HTTPS support or a configured domain with TLS are options. Do not expose the unencrypted gateway or Ollama publicly. Restrict access to pilot testers; configure reverse-proxy connection and request-rate limits, disable body logging.
8. In the app, open M.S Intelligence → Настроить собственный ИИ. Enter the HTTPS endpoint and the access key, read the disclosure, then explicitly enable. The key is stored in the iPhone Keychain. No financial files are uploaded. Report summaries may contain business names or financial information; only connect a trusted server.
9. Load a real report and ask a question. The answer label identifies M.S Core on successful model responses; if unavailable, local answers are displayed with a notice.

## Tests

`cd IntelligenceServer && python -m unittest -v`

The automated tests use a mocked Ollama response, not real inference. Before a pilot, test the actual downloaded model on representative, consented business reports and check numeric accuracy, context, latency and isolation. The app does not upload data until configured by the user.

## Production prerequisites

A dedicated M.S project, individual authentication and token revocation, per-account quotas, tenant isolation, operational monitoring without logging sensitive information, and real-device validation are needed before commercial distribution. The shared pilot token is not a production multi-tenant identity system. There is no provisioned production server in this repository. Do not place keys in GitHub or the IPA.

Qwen3: https://github.com/QwenLM/Qwen3 (Apache 2.0 open-weight model).
Ollama API: https://docs.ollama.com/api/chat.
