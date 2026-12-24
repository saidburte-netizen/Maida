# SMS provider decision (not required for authentication)

Authentication is password-only: email/password signup, sign-in and password
reset, with phone/password supported for existing phone identities. Supabase
Auth SMS/email OTP confirmations are disabled in `supabase/config.toml`, and no
SMS provider or sender ID is required to sign in, create staff or recover a
password.

Phone numbers remain optional profile/contact data and an established phone
identity can still use phone + password. If operations later decides to send
transactional SMS notifications (not login codes), choose a provider using
this checklist:

| Decision | Suggested default |
| --- | --- |
| Provider | Local Ethiopian aggregator with delivery receipts if available |
| Sender ID / shortcode | Provider-approved sender ID tested across Ethio Telecom and Safaricom |
| Message template | Transactional notice only; never include credentials or OTP codes |
| Rate limits and spend | Per-recipient and per-hour caps, cost alerts, no bulk retry loops |
| Secrets | Store provider credentials in the Supabase project secret store, never in git |
| Logging | Log provider message id/status only; never log message bodies or phone numbers unnecessarily |

## Current committed configuration

`supabase/config.toml` sets password minimum length to 8, disables email
confirmation and removes SMS/OTP auth requirements. Local development seed
accounts sign in with password only. No SMS hook, Twilio/Vonage secret or test
OTP mapping should be added unless a future approved feature needs SMS
notifications.
