# Notifications — Backend Spec

Two layers, built in this order:

1. **In-app feed:** the bell on the home map plus the Notifications screen. The
   app already implements this contract (`notifications_service.dart`,
   `notification_center.dart`, `features/notifications/`) and shows
   "Notifications are coming soon" until it exists.
2. **Push notifications (FCM):** alerts when the app is closed. Needs the
   backend pieces below *plus* a Firebase project on the app side (section 6).

Conventions follow `api.md`: Bearer token, identity from the token,
`{detail, code}` errors, ISO 8601 UTC timestamps.

---

## 1. Data model (PostgreSQL)

```sql
CREATE TABLE notifications (
  id            BIGSERIAL PRIMARY KEY,
  user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,  -- recipient
  type          TEXT    NOT NULL,          -- see section 2
  title         TEXT    NOT NULL,          -- already rendered, <= 80 chars
  body          TEXT    NOT NULL DEFAULT '',
  data          JSONB   NOT NULL DEFAULT '{}',  -- deep-link ids
  actor_user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
  dedupe_key    TEXT,                      -- e.g. 'challenge:42:99:2026-10-24'
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  read_at       TIMESTAMPTZ
);
CREATE INDEX notifications_feed   ON notifications (user_id, created_at DESC, id DESC);
CREATE INDEX notifications_unread ON notifications (user_id) WHERE read_at IS NULL;
CREATE UNIQUE INDEX notifications_dedupe ON notifications (user_id, dedupe_key)
  WHERE dedupe_key IS NOT NULL;

-- For push (section 5)
CREATE TABLE device_tokens (
  token       TEXT PRIMARY KEY,
  user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  platform    TEXT NOT NULL CHECK (platform IN ('android', 'ios', 'web')),
  app_version TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_seen   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX device_tokens_user ON device_tokens (user_id);

CREATE TABLE notification_settings (
  user_id  INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  push_enabled BOOLEAN NOT NULL DEFAULT true,
  muted_types  TEXT[]  NOT NULL DEFAULT '{}'   -- e.g. {'club_joined'}
);
```

Retention: delete rows older than 90 days in a daily job.

---

## 2. Which events create notifications

Create the row **in the same transaction** as the action that caused it. Then
send push asynchronously (section 5); never inside the request.

| `type` | Recipient | Created by | `data` | Example title / body |
| :--- | :--- | :--- | :--- | :--- |
| `friend_request` | target runner | `POST /friends/requests` (not when it auto-accepts) | `{request_id}` | "priya_r wants to be friends" / "Tap to accept or decline." |
| `friend_accepted` | original sender | `/friends/requests/{id}/accept`, or an auto-accept | `{user_id}` | "runvicky accepted your friend request" |
| `territory_challenged` | territory owner | `POST /territories/{id}/challenge`, the first open challenge per challenger | `{territory_id, challenge_id}` | "@karthik challenged Marina Circuit Alpha" / "Beat 5'45"/km to hold it." |
| `territory_lost` | previous owner | `claim-from-run` → `takeover` | `{territory_id}` | "You lost Marina Circuit Alpha" / "@runvicky ran it faster." |
| `territory_defended` | owner | `claim-from-run` → `challenge_failed` | `{territory_id}` | "Marina Circuit Alpha held!" / "@karthik was 9 s/km too slow." |
| `badge_earned` | runner | `/runs/{id}/finish`, `claim-from-run` | `{badge_key}` | "New badge: 10K Club" |
| `club_joined` | (optional) club members | `/clubs/{id}/join` | `{club_id, user_id}` | "meena.run joined Chennai Runners" |
| `system` | anyone | admin tooling | `{}` or `{url}` | "Season 2 starts Monday" |

* **Actor:** set `actor_user_id` for anything triggered by another runner. The app shows their photo with a small type icon on top.
* **Dedupe:** use `dedupe_key` so repeated actions don't spam. Insert with `ON CONFLICT DO NOTHING`. For example, one `territory_challenged` per (territory, challenger, day).
* **Self-notifications:** never notify a runner about their own action.

---

## 3. Feed endpoints (the app calls these today)

### `GET /api/v1/notifications?limit=30&cursor={c}`
* **Pagination:** newest first, by keyset. `cursor` is opaque; encode the last `(created_at, id)`. `limit` max 50. `next_cursor` is `null` on the last page.
* **Response `200`:**
```json
{
  "unread_count": 2,
  "next_cursor": "MjAyNi0xMC0yNFQwODowMDowMFp8MTIz",
  "notifications": [
    {
      "id": 123,
      "type": "friend_request",
      "title": "priya_r wants to be friends",
      "body": "Tap to accept or decline.",
      "created_at": "2026-10-24T08:00:00Z",
      "read": false,
      "data": { "request_id": 10 },
      "actor": {
        "user_id": 3, "username": "priya_r", "first_name": "Priya",
        "avatar_url": "https://cdn.baserun.app/avatars/3/a1.jpg",
        "territory_color": "#00B0FF"
      }
    }
  ]
}
```
`actor` uses the `RunnerSummary` shape from `friends_api.md`, or is `null`.
The app reads `data.territory_id` and `data.request_id` to deep-link. Unknown
`type`s still render, so you can add new types without an app update.

### `GET /api/v1/notifications/unread-count`
Polled by the app every 60 s while it's open, so keep it cheap (uses the
partial index).
```json
{ "unread_count": 2 }
```

### `POST /api/v1/notifications/{id}/read`
* **Effect:** sets `read_at` and is idempotent.
* **Response `200`:** `{ "status": "success" }`.
* **Errors:** `404` with a specific `detail` if the notification isn't the caller's.

### `POST /api/v1/notifications/read-all`
* **Effect:** marks every unread notification read.
* **Response `200`:** `{ "status": "success", "updated": 2 }`.

> As with friends: a missing *resource* must return a specific `detail`. The
> app treats FastAPI's generic `404 {"detail": "Not Found"}` as "not deployed
> yet".

---

## 4. Settings (optional, for a later settings screen)
* `GET /api/v1/notifications/settings` returns `{ "push_enabled": true, "muted_types": [] }`.
* `PUT /api/v1/notifications/settings` takes the same body.
* Muted types still appear in the feed but skip push.

---

## 5. Push notifications (FCM)

Firebase Cloud Messaging covers **Android, iOS (through your APNs key uploaded
to Firebase) and web** with one API.

### Device registration
* `POST /api/v1/devices` with body `{ "token": "<FCM token>", "platform": "android", "app_version": "1.0.0" }`.
  * Upsert on `token`. If the token belonged to another user, move it to the caller, since it's the same phone after a re-login.
  * Update `last_seen`.
  * Respond `200` `{ "status": "success" }`.
* `DELETE /api/v1/devices/{token}`: the app calls it on logout, so a shared phone stops getting the old runner's alerts.
* Also delete a user's tokens when their account is deleted, and tokens unseen for 60 days.

### Sending
1. **After commit:** once the notification row is committed, enqueue a job. Use your worker or queue, or FastAPI `BackgroundTasks` as a minimum. Vercel functions can't run long background work, so use a queue such as Upstash QStash or a Supabase Edge Function.
2. **Skip** when the user has `push_enabled = false`, or the type is in `muted_types`.
3. **Send** to each of the user's tokens with the **FCM HTTP v1 API** (`POST https://fcm.googleapis.com/v1/projects/<project>/messages:send`), authenticating with a service account:
   ```json
   {
     "message": {
       "token": "<device token>",
       "notification": { "title": "priya_r wants to be friends", "body": "Tap to accept or decline." },
       "data": { "notification_id": "123", "type": "friend_request", "request_id": "10" },
       "android": { "priority": "high", "notification": { "channel_id": "social", "tag": "friend_request_10" } },
       "apns": { "payload": { "aps": { "badge": 2, "thread-id": "social" } } }
     }
   }
   ```
   * `data` values must be **strings**.
   * `tag` / `thread-id` group related alerts.
   * The iOS `badge` is the unread count.
4. **Clean up tokens:** when FCM returns `UNREGISTERED` or `INVALID_ARGUMENT` for a token, delete it.
5. **Rate limit:** at most about 20 pushes per user per hour. Collapse bursts, e.g. "3 new friend requests".
6. **Quiet hours (nice-to-have):** hold non-urgent pushes between 22:00 and 07:00 in the runner's timezone.

---

## 6. What the app still needs for push
In-app notifications work without this. For alerts when the app is closed:
1. **Firebase project:** create one, then add `android/app/google-services.json` (and `GoogleService-Info.plist` once there's an iOS app).
2. **Dependencies:** add `firebase_core` and `firebase_messaging`, plus the Google Services Gradle plugin.
3. **Permission:** ask for notification permission on Android 13+ and iOS (`POST_NOTIFICATIONS` is already in the manifest). Ask at a meaningful moment, such as after the first friend request, not at launch.
4. **Tokens:** after login, get the FCM token and call `POST /api/v1/devices`. Listen for token refresh, and call `DELETE /api/v1/devices/{token}` on logout.
5. **Taps:** when a push is tapped, read `data.type`, `data.territory_id` and `data.request_id` and open the same screens the in-app feed opens. Also refresh the bell count.

Share the Firebase project details and I can wire steps 2–5.

---

## 7. Test checklist
* Each event in section 2 creates exactly one notification for the right recipient, and none for the actor.
* Repeating a challenge on the same day creates no duplicate (dedupe).
* The feed is newest first and paginates by cursor without gaps or duplicates when new rows arrive mid-scroll.
* `unread-count` matches the feed; `read` and `read-all` update it.
* Another runner's notification id returns `404` with a specific `detail`.
* Push: the token is registered on login and removed on logout. A dead token is pruned after an `UNREGISTERED` response. Muted types don't push.
