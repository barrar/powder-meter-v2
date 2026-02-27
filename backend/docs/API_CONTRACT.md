# Powder Meter Backend API (v1)

Base URL (prod): `https://<region>-<project>.cloudfunctions.net/api`

All `/v1/*` routes require:
- `Authorization: Bearer <Firebase ID token>`
- `X-Firebase-AppCheck: <token>` (when `REQUIRE_APP_CHECK=true`, default)

## Error Envelope

```json
{
  "error": {
    "code": "INVALID_ARGUMENT",
    "message": "Invalid request body.",
    "details": {}
  }
}
```

## Routes

### `GET /health`
Health check (no auth).

### `GET /v1/locations`
Returns state + resort catalog plus default alert profile.

### `GET /v1/forecast?locationId=<id>`
Returns normalized NOAA forecast windows matching web app semantics.

### `GET /v1/alert-rules`
Returns current user alert rules.

### `PUT /v1/alert-rules/:ruleId`
Upserts a rule.

Body:
```json
{
  "locationId": "bachelor",
  "minSnowInches": 6,
  "maxRainProbability": 20,
  "maxWindMph": 20,
  "lookaheadDays": 7,
  "enabled": true
}
```

### `GET /v1/alerts/inbox?cursor=<iso>&limit=25`
Returns paginated alert inbox entries.

### `POST /v1/devices/register`
Registers an iOS/Android FCM token.

### `POST /v1/devices/unregister`
Disables a device by `deviceId` or `fcmToken`.
