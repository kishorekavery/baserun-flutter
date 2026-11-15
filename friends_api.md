# Friends & Friend Requests — Backend Spec

Adds runner-to-runner friendships to the BaseRun API. The Flutter app already
implements this contract (`lib/data/services/friends_service.dart`,
`lib/features/friends/`) and shows "Friends are coming soon" until these
routes exist. Conventions follow `api.md`:

* All routes require `Authorization: Bearer <TOKEN>`; **the caller's identity
  always comes from the token** (never from the body or query).
* Errors return `{ "detail": "...", "code": "..." }`.
* Timestamps are ISO 8601 UTC (`2026-10-24T08:00:00Z`).
* **Important for the app:** a missing *resource* must return a specific
  `detail` (e.g. `"User not found"`). The app treats FastAPI's generic
  `404 {"detail": "Not Found"}` as "this feature isn't deployed yet".

---

## 1. Data model (PostgreSQL)

Use the same id type as `users.id`.

```sql
CREATE TABLE friend_requests (
  id            BIGSERIAL PRIMARY KEY,
  from_user_id  INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  to_user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status        TEXT    NOT NULL DEFAULT 'pending'
                CHECK (status IN ('pending', 'accepted', 'declined', 'cancelled')),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  responded_at  TIMESTAMPTZ,
  CHECK (from_user_id <> to_user_id)
);

-- At most one pending request per pair, in either direction.
CREATE UNIQUE INDEX friend_requests_one_pending_per_pair
  ON friend_requests (LEAST(from_user_id, to_user_id), GREATEST(from_user_id, to_user_id))
  WHERE status = 'pending';
CREATE INDEX friend_requests_incoming ON friend_requests (to_user_id)   WHERE status = 'pending';
CREATE INDEX friend_requests_outgoing ON friend_requests (from_user_id) WHERE status = 'pending';

-- Symmetric: store BOTH (a, b) and (b, a) so "my friends" is one index scan.
CREATE TABLE friendships (
  user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  friend_id  INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, friend_id),
  CHECK (user_id <> friend_id)
);
```

---

## 2. Shared objects

### `RunnerSummary`
Returned by every endpoint that lists runners.

```json
{
  "user_id": 2,
  "username": "runvicky",
  "first_name": "Vicky",
  "last_name": "S",
  "avatar_url": "https://assets.baserun.app/avatars/runner_02.png",
  "territory_color": "#E91E63",
  "club_name": "Chennai Runners",
  "total_km": 120.4,
  "bases_held": 9,
  "friendship_status": "friends",
  "request_id": null,
  "friends_since": "2026-10-20T10:00:00Z"
}
```

| Field | Notes |
| :--- | :--- |
| `friendship_status` | Relative to the caller: `none`, `friends`, `outgoing_pending`, `incoming_pending`, `self`. |
| `request_id` | Id of the pending request between caller and this runner, else `null`. The app uses it to accept or withdraw from search results. |
| `friends_since` | Only in `GET /api/v1/friends`. |
| `total_km`, `bases_held`, `club_name`, `avatar_url` | Optional; omit or `null` if unknown. |

How to compute `friendship_status` for caller `me` and runner `u`, in order:
1. `u == me` → `self`
2. a row `(me, u)` exists in `friendships` → `friends`
3. a pending request `from = me, to = u` exists → `outgoing_pending`
4. a pending request `from = u, to = me` exists → `incoming_pending`
5. otherwise → `none`

### `FriendRequestItem`
```json
{
  "id": 10,
  "direction": "incoming",
  "status": "pending",
  "user": { "...RunnerSummary of the OTHER runner..." },
  "created_at": "2026-10-24T08:00:00Z"
}
```
`direction` is `incoming` (they asked you) or `outgoing` (you asked them).
`user` is always the other runner, never the caller.

### `FriendActionResponse`
Returned by every write endpoint.
```json
{
  "status": "success",
  "message": "Friend request sent to @meena.run",
  "friendship_status": "outgoing_pending",
  "request_id": 101
}
```
`friendship_status` is the new state after the action. The app shows `message` in a snackbar.

---

## 3. Endpoints

### `GET /api/v1/users/search?q={query}&limit={n}` — Find Runners
* **Query:** `q` is 2–32 characters (otherwise `422`); `limit` defaults to 20, max 50.
* **Matching:** case-insensitive against `username` (prefix *or* contains) and `first_name` / `last_name`.
* **Ordering:** exact username match, then friends, then prefix matches, then alphabetical.
* **Results:** include the caller (as `self`) when they match.
* **Response `200`:**
```json
{ "query": "ru", "results": [ { "...RunnerSummary..." } ] }
```

### `GET /api/v1/friends` — My Friends
* **Ordering:** friends sorted by `username`.
* **`incoming_pending_count`:** powers the app's red badge on Profile → Friends.
* **Response `200`:**
```json
{
  "total": 1,
  "incoming_pending_count": 2,
  "friends": [ { "...RunnerSummary with friends_since..." } ]
}
```

### `GET /api/v1/friends/requests` — Pending Requests
* **Contents:** pending requests only, in both directions, newest first.
* **Response `200`:**
```json
{
  "incoming": [ { "...FriendRequestItem..." } ],
  "outgoing": [ { "...FriendRequestItem..." } ]
}
```

### `POST /api/v1/friends/requests` — Send Request
* **Body:** `{ "to_user_id": 5 }`. Optionally also accept `{ "username": "meena.run" }`, matched case-insensitively.
* **Rules, in order:**
  1. Target is the caller → `400 BAD_REQUEST` "You can't add yourself".
  2. Target doesn't exist → `404 NOT_FOUND` "User not found".
  3. Already friends → `409 CONFLICT` "You are already friends".
  4. Caller already has a pending request to the target → `409 CONFLICT` "Friend request already sent".
  5. **The target already asked the caller → accept that request instead** (same as `/accept`). Respond `200` with `friendship_status: "friends"` and a message like "You are now friends with @x".
  6. Otherwise insert a pending request. Respond `200` with `friendship_status: "outgoing_pending"` and the new `request_id`.
* **Rate limit (recommended):** at most 50 pending outgoing requests per runner, and 30 sends per hour. Beyond that → `429 TOO_MANY_REQUESTS`.

### `POST /api/v1/friends/requests/{request_id}/accept` — Accept
* **Who:** only the recipient (`to_user_id`). Anyone else → `403 FORBIDDEN`.
* **State:** the request must be `pending`, otherwise `409 CONFLICT` "Request is no longer pending". Unknown id → `404` "Friend request not found".
* **In one transaction:**
  1. Set `status = 'accepted'` and `responded_at = now()`.
  2. Insert `(from, to)` and `(to, from)` into `friendships` with `ON CONFLICT DO NOTHING`.
* **Response `200`:** `friendship_status: "friends"`.

### `POST /api/v1/friends/requests/{request_id}/decline` — Decline
* **Who and state:** recipient only, request must be pending; same errors as `/accept`.
* **Effect:** set `status = 'declined'` and `responded_at = now()`.
* **Notifications:** the sender is *not* notified. They see the request disappear and can send a new one later; consider a 7-day cooldown.
* **Response `200`:** `friendship_status: "none"`.

### `DELETE /api/v1/friends/requests/{request_id}` — Withdraw
* **Who and state:** sender only (`403` otherwise), request must be pending (`409` otherwise).
* **Effect:** set `status = 'cancelled'`.
* **Response `200`:** `friendship_status: "none"`.

### `DELETE /api/v1/friends/{user_id}` — Unfriend
* **Effect:** delete both `friendships` rows.
* **Errors:** `404` "You are not friends with this runner" if no row exists.
* **Response `200`:** `friendship_status: "none"`.

### Errors summary
| HTTP | `code` | When |
| :--- | :--- | :--- |
| 400 | `BAD_REQUEST` | Adding yourself |
| 401 | `UNAUTHORIZED` | Missing/invalid/revoked token |
| 403 | `FORBIDDEN` | Accept/decline someone else's incoming request; withdraw someone else's outgoing one |
| 404 | `NOT_FOUND` | Unknown user / request / friendship (always with a specific `detail`) |
| 409 | `CONFLICT` | Already friends, already requested, request no longer pending |
| 422 | `VALIDATION_ERROR` | `q` too short/long, bad body |
| 429 | `TOO_MANY_REQUESTS` | Rate limit exceeded |

On `409`, the app reloads its lists, so a conflict from a race (e.g. both runners act at once) self-corrects.

---

## 4. Implementation notes

* **Races:** two runners sending to each other at the same moment hit the
  partial unique index. Catch the unique violation and run the auto-accept
  path, so the second sender becomes friends rather than seeing an error.
  For accept/decline, `SELECT ... FOR UPDATE` the request row first.
* **One status query for lists:** compute `friendship_status` and
  `request_id` for a page of runners in a single query (`LEFT JOIN friendships`
  and `LEFT JOIN friend_requests ... WHERE status = 'pending'` on either
  direction) instead of one query per runner.
* **Deleted accounts:** `ON DELETE CASCADE` removes their requests and friendships.
* **Privacy:** never return `email` in `RunnerSummary`.
* **FastAPI sketch:**
  ```python
  router = APIRouter(prefix="/api/v1", tags=["friends"])

  @router.get("/users/search", response_model=RunnerSearchResponse)
  def search(q: str = Query(min_length=2, max_length=32), limit: int = Query(20, le=50),
             me: User = Depends(get_current_user)): ...

  @router.get("/friends", response_model=FriendsResponse)
  @router.get("/friends/requests", response_model=FriendRequestsResponse)
  @router.post("/friends/requests", response_model=FriendActionResponse)
  @router.post("/friends/requests/{request_id}/accept", response_model=FriendActionResponse)
  @router.post("/friends/requests/{request_id}/decline", response_model=FriendActionResponse)
  @router.delete("/friends/requests/{request_id}", response_model=FriendActionResponse)
  @router.delete("/friends/{user_id}", response_model=FriendActionResponse)
  ```

### Optional, later
These are not required by the current app:
* **`friendship_status` on existing endpoints:** add `friendship_status` and `request_id` to `GET /users/{user_id}/profile` and to club leaderboard members. Today the app's leaderboard button just sends a request and handles the `409`.
* **Push notification:** notify the recipient when a request arrives.
* **Blocking:** `POST /api/v1/friends/{user_id}/block`, which hides the runner from search and rejects their requests.

---

## 5. Test checklist

* Send, then accept: both runners list each other in `/friends`, `incoming_pending_count` drops, and `friends_since` is set.
* Send, then decline: the request disappears for both, with no friendship. The sender can send again.
* Send, then withdraw: the request disappears for both.
* A sends to B while B already has a pending request to A: they become friends, and no second pending row exists.
* Simultaneous A→B and B→A: they end up friends, with exactly one accepted request.
* Errors:
  * a duplicate send, already friends, or acting on a non-pending request each return `409`;
  * accepting someone else's request returns `403`;
  * an unknown id returns `404` with a specific `detail`.
* Search:
  * a query shorter than 2 characters returns `422`;
  * matching is case-insensitive;
  * the caller appears as `self`;
  * no emails are returned.
* Unfriend deletes both rows, and a second unfriend returns `404`.
* Deleting a user removes their requests and friendships.
