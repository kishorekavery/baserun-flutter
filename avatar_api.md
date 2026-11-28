# Profile Photo Upload — Backend Spec

The app (`lib/data/services/avatar_service.dart`,
`lib/features/profile/editable_avatar.dart`) already uses this contract and
shows "Photo uploads are coming soon" until it exists. Conventions follow
`api.md` (Bearer token, identity from the token, `{detail, code}` errors).

## What the app already does before uploading
The same pre-processing big apps do, so uploads are small and safe:
* **Crop:** the runner crops to a circle in-app, and the upload is a **square** image.
* **Rotation:** applies the camera's EXIF orientation, so the photo is upright.
* **Size:** resized to **512 × 512**, JPEG quality 85, typically 50–120 KB.
* **EXIF stripped:** camera photos can contain the GPS location of the runner's home.

**The server must still validate and re-process everything.** Never trust the client.

---

## `POST /api/v1/users/me/avatar` — Upload / Replace Photo
* **Auth:** `Bearer <TOKEN>`
* **Body:** `multipart/form-data` with one file field **`file`**. The app sends `filename="avatar.jpg"`, `Content-Type: image/jpeg`.
* **Server pipeline:**
  1. **Size:** reject bodies over **5 MB** with `413 PAYLOAD_TOO_LARGE`. Enforce it while streaming, not after reading everything.
  2. **Type:** detect it from the file's *magic bytes*, not the filename or header. Accept JPEG, PNG and WebP (and HEIC if your image library supports it). Anything else → `415 UNSUPPORTED_MEDIA_TYPE`.
  3. **Decode:** open with a safe decoder (Pillow) and set a pixel limit (`Image.MAX_IMAGE_PIXELS`) to block decompression bombs.
  4. **Normalize:** run `ImageOps.exif_transpose`, center-crop to a square if needed, and convert to RGB, flattening transparency onto white.
  5. **Variants:** produce **512 px** (`avatar_url`) and **128 px** (`avatar_thumb_url`, optional). Re-encode as JPEG q≈82 or WebP, which **drops all metadata**.
  6. **Store:** use object storage behind a CDN. You already use Supabase, so Supabase Storage works, or S3 + CloudFront. Key: `avatars/{user_id}/{uuid}.jpg`, with a **new key on every upload** so CDN caching never serves a stale photo.
  7. **Cache headers:** `Cache-Control: public, max-age=31536000, immutable`.
  8. **Save:** update `users.avatar_url`, then delete the previous object asynchronously.
* **Response `200`:** the same shape as `PUT /users/identity`, so the app can reuse its model.
```json
{
  "user_id": "14",
  "username": "chennairunner",
  "territory_color": "#00E5FF",
  "avatar_url": "https://cdn.baserun.app/avatars/14/6f1c2b9e.jpg",
  "avatar_thumb_url": "https://cdn.baserun.app/avatars/14/6f1c2b9e_128.jpg",
  "message": "Profile photo updated"
}
```
* **Errors:**
  * `400` unreadable or corrupt image
  * `413 PAYLOAD_TOO_LARGE`
  * `415 UNSUPPORTED_MEDIA_TYPE`
  * `429` more than 10 uploads per hour

## `DELETE /api/v1/users/me/avatar` — Remove Photo
* **Auth:** `Bearer <TOKEN>`.
* **Effect:** set `users.avatar_url = ''` (or `null`) and delete the stored objects.
* **Response `200`:** the same shape as above, with an empty `avatar_url` and `"message": "Profile photo removed"`. The app then shows the runner's initials.

---

## Everywhere avatars appear
Return the current `avatar_url` in every place that already exposes one:
* `/users/me`, the login and register responses
* `owner_avatar` (territories)
* leaderboard `runner_avatar`
* friends `RunnerSummary.avatar_url`

Because each upload gets a new URL, clients pick up the change on their next fetch.

## Optional
* **Moderation:** run uploads through a safety classifier such as Google Cloud Vision SafeSearch or AWS Rekognition, and hold flagged photos for review.
* **`avatar_thumb_url`:** use it in lists to save bandwidth. The app already decodes at display size, so this is a nice-to-have.

## FastAPI sketch
```python
@router.post("/api/v1/users/me/avatar", response_model=IdentityResponse)
async def upload_avatar(file: UploadFile, me: User = Depends(get_current_user)):
    data = await read_limited(file, max_bytes=5 * 1024 * 1024)        # 413
    kind = sniff_image_type(data)                                       # 415
    img = ImageOps.exif_transpose(Image.open(io.BytesIO(data))).convert("RGB")
    img = center_square(img)
    url = storage.put(f"avatars/{me.id}/{uuid4().hex}.jpg",
                      to_jpeg(img.resize((512, 512), Image.LANCZOS)),
                      cache_control="public, max-age=31536000, immutable")
    old = me.avatar_url
    me.avatar_url = url
    db.commit()
    background_tasks.add_task(storage.delete_url, old)
    return identity_response(me, message="Profile photo updated")

@router.delete("/api/v1/users/me/avatar", response_model=IdentityResponse)
def remove_avatar(me: User = Depends(get_current_user)): ...
```

## Test checklist
* A 4000×3000 phone photo comes back as 512×512 and upright, with no EXIF.
* A PNG with transparency has a white background.
* A 6 MB file returns `413`; a `.exe` renamed to `.jpg` returns `415`.
* Two uploads in a row produce different URLs, and the old object is deleted.
* Removing the photo gives an empty `avatar_url` everywhere it appears.
