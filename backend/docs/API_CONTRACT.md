# Powder Meter Client Data Contracts

The app no longer uses custom HTTP API endpoints for forecast, alert rules, inbox, or devices.
Clients authenticate with Firebase Auth (anonymous auth enabled) and read/write Firebase data directly.

## Firestore Contract

Path:
- `users/{uid}/alertRules/{ruleId}` (client read/write)
- `users/{uid}/devices/{deviceId}` (client read/write)
- `users/{uid}/alertInbox/{inboxId}` (client read-only)
- `users/{uid}/notificationLedger/{entryId}` (client read-only)

Notes:
- `alertInbox` and `notificationLedger` are write-protected for clients; scheduled backend jobs write these.
- Firestore access is scoped to `request.auth.uid == uid`.

## Realtime Database Contract

Flutter clients read forecast snapshots from RTDB.

Path:
- `/public/v1/forecastByLocation/{locationId}`

Auth:
- `.read` allowed for authenticated users (`auth != null`)
- client writes denied

Payload:
```json
{
  "locationId": "bachelor",
  "generatedAt": "2026-03-31T20:10:00.000Z",
  "forecast": []
}
```
