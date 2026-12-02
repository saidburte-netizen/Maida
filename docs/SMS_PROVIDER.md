# SMS / OTP Provider

## Current state
The backend is built against Supabase Auth phone OTP configuration. Supabase supports phone providers such as Twilio; the exact provider is an open deployment decision.

## Local / staging
- Use Supabase test phone numbers and OTPs configured in Supabase Auth settings.
- Do not hard-code OTPs in app or backend code.
- Never log OTPs or raw phone numbers.

## Production setup (provider-agnostic checklist)
1. Choose a Supabase-supported SMS provider (e.g., Twilio).
2. Create provider account and sender/phone capability for Ethiopia (+251) as required.
3. Configure provider credentials in Supabase Auth provider settings (server-side only).
4. Set OTP config in `supabase/config.toml` / Supabase dashboard:
   - OTP length: 6
   - OTP expiry: 300s
   - Resend interval: 60s
   - Rate limits enabled
5. Add test phone numbers for staging.
6. Verify delivery, resend limits, expiry, and invalid OTP behavior.
7. Document chosen provider, sender ID, cost limits, and incident contacts.

## Fallback
- Email OTP fallback is behind feature flag `EMAIL_OTP_FALLBACK`.
- Enable only when email auth is configured and product approves fallback UX.

## Open decision
- **SMS provider selection**: Twilio vs alternative supported by Supabase and available for Ethiopian delivery. Requires owner decision before production launch.
