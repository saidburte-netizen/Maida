# SMS provider decision

Phone OTP is the primary authentication method. `supabase/config.toml` already
sets the policy: 6 digits, 5-minute expiry, 60-second resend interval, 30 SMS
per hour, and local-only test OTPs. The **provider** is deliberately not chosen
yet.

## What must be decided

| Decision | Why it matters | Suggested default |
| --- | --- | --- |
| Provider | Deliverability to Ethio Telecom/Safaricom numbers, sender ID rules, price in ETB, invoice currency | A local aggregator if it supports a custom Auth Hook |
| Sender ID / shortcode | Alphanumeric sender IDs are not universally delivered in Ethiopia | Use the provider-approved sender ID; test on all networks |
| Message template | Must include code and expiry; stay within one SMS segment | `Maida SACCO: {code} is your verification code. Expires in 5 minutes.` |
| Rate limits and fraud controls | SMS pumping can be expensive | Keep `sms_sent = 30` per hour, add per-IP and per-number caps at the provider |
| Test numbers | Real members must never receive local test codes | Keep only `251900000001..3` in `[auth.sms.test_otp]`, never in production config |

## Option A — Supabase built-in provider (fastest)

Supabase Auth supports Twilio, MessageBird, Vonage and Textlocal-style
providers. Configure credentials through environment substitution, never in git:

```toml
# Example only; confirm field names against the Supabase CLI version in use.
[auth.sms.twilio]
enabled = true
account_sid = "env(TWILIO_ACCOUNT_SID)"
message_service_sid = "env(TWILIO_MESSAGE_SERVICE_SID)"
auth_token = "env(TWILIO_AUTH_TOKEN)"
```

Pros: no extra service to run. Cons: international SMS routes to Ethiopia may be
slow or expensive, and local sender IDs may not be supported. Run a pilot with
at least 50 numbers across both major networks before committing.

## Option B — Custom `send_sms` Auth Hook (recommended for Ethiopia)

Supabase Auth can call an HTTP hook instead of a built-in provider. Deploy a
`send-sms` Edge Function that:

1. Validates the hook payload and the `Authorization` header.
2. Normalises the phone number to E.164 (`+251...`).
3. Calls the Ethiopian aggregator with the approved sender ID.
4. Logs provider message id and status **without logging the OTP**.
5. Returns 2xx only after the provider accepts the message, so Auth can surface
   delivery failures.

Pros: local sender ID, local billing, one place to swap providers. Cons: one
more function to secure and monitor.

If this option is chosen, add:

- `supabase/functions/send-sms/index.ts` (not included yet; it depends on the
  provider contract).
- Provider credentials in the project secret store (`SMS_API_KEY`,
  `SMS_SENDER_ID`, `SMS_API_URL`).
- A hook secret shared with Supabase Auth and verified with a constant-time
  comparison.
- Metrics: accepted, rejected, provider latency, delivery receipts.

## Configuration that is already committed

`supabase/config.toml`:

```toml
[auth.sms]
enabled = true
enable_signup = true
enable_confirmations = true
template = "Your Maida SACCO verification code is {{ .Code }}. It expires in 5 minutes."
otp_length = 6
otp_expiry = 300
max_frequency = "60s"

[auth.sms.test_otp]
"251900000001" = "123456"
"251900000002" = "123456"
"251900000003" = "123456"
```

`[auth.sms.test_otp]` is for local/staging only. Production must not load it.
`docs/DEV_SETUP.md#production-secrets` lists the environment variables the
deploy pipeline expects.

## Security checklist

- Never log the OTP or the full request body from the SMS hook.
- Rate-limit at Auth, at the Edge Function and at the provider.
- Block VOIP/virtual numbers where the provider supports it.
- Rotate provider credentials on staff change; store them in the Supabase
  project secret store, not in `.env` committed to the repo.
- Monitor spend per hour and alert on unusual country prefixes.
- Keep email OTP fallback disabled until the product explicitly decides to allow
  it (`email_otp_fallback_enabled = false` by default).

## Open questions for the provider meeting

1. Which Ethiopian aggregator is already used by finance/operations?
2. What is the approved sender ID and its delivery coverage per network?
3. What is the per-SMS cost and invoice currency?
4. Does the contract support delivery receipts and a test sandbox?
5. Who owns the provider account and rotates its credentials?
