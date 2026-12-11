# M.S billing pilot

The iOS application uses a random 256-bit installation credential kept in device-only Keychain. The server stores its SHA-256 hash and timestamps, not the credential itself. An installation is not an authenticated user account: account recovery, device transfer, anti-abuse/App Attest and shared subscription accounts need additional work before commercial rollout. First verified launch starts a 14-day trial for new and existing installations. The current access lease lasts 15 minutes; saved reports remain readable when offline or expired.

The isolated billing schema and ms-billing Edge Function provide status and order creation. Plan prices are set server-side. The wallet flow is a one-time monthly purchase (not auto-renewal). An order is linked to its installation. Closing the browser never activates it. Signed callbacks validate the exact payer amount, RUB, operation identifier and label. Duplicate notifications cannot extend the period twice. Mismatched and independent duplicate payments require manual reconciliation. Switching plans during a paid period is disabled.

## Enable only after confirming legal/merchant eligibility and testing

- Personal YooMoney wallets are generally not for business use, with exceptions including eligible NPD/self-employed status. Confirm applicable wallet agreement and tax/receipt obligations. For other merchants use YooKassa instead.
- Digital subscriptions distributed through the App Store generally require StoreKit or an authorized alternative in the applicable storefront. This prototype targets sideloaded IPA.
- Set MS_YOOMONEY_RECEIVER (eligible recipient wallet number) and MS_YOOMONEY_WEBHOOK_SECRET in server function secrets, never in the app, Git or chat.
- Configure wallet HTTP notifications at https://hkpggfhqxxqegdhrwiue.supabase.co/functions/v1/ms-billing. YooMoney permits one notification address per wallet; do not overwrite existing integrations without a shared router.
- Verify provider callbacks in a controlled test, confirm receipts and refund handling, then set MS_YOOMONEY_ENABLED=true. Leave disabled until then.
- The payment browser uses the official YooMoney quickpay form; provider receives payment details. The current HMAC-SHA256 sign field replaces obsolete SHA-1.
- The current Intelligence endpoints remain available for earlier app builds; commercial abuse protection and cloud quota enforcement must be added before public launch.

No live charges or merchant secrets are configured in this commit.
