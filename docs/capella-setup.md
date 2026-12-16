# Capella setup (free tier)

> **Warning: the free tier turns off the cluster and App Services after 72 hours of inactivity.**
> Turn both on and run `scripts/test-access-rules.sh` **the day before the interview**, and again
> an hour before. A paused App Endpoint shows **Offline**; see step 8.

These are the exact steps for SAG Wagon. They are written so Matt can redo them by hand. The
"Status" column in `docs/ai-dlc/operations.md` records what Claude actually configured.

Names used everywhere:

| Thing | Name |
|---|---|
| Bucket | `sag-wagon` |
| Scope | `sag` |
| Collections | `guides`, `requests`, `dispatches` (synced). `guide_phrases` is never created on the server. |
| App Endpoint | `sag-wagon` |
| App Role | `sag` |
| App Users | `rider1`, `rider2` (no role), `sag1` (role `sag`) |

## 1. Account and free tier

1. Go to <https://cloud.couchbase.com/sign-up> and sign up (GitHub, Google, or email).
2. When asked, choose the **Free** tier. No credit card is needed. If a page ever asks for one, stop.
3. Capella creates (or offers to create) a free operational cluster. Accept the defaults and pick the
   region nearest you.

## 2. Bucket, scope, collections

1. Open the cluster. Go to **Data Tools > Buckets** (or **Databases > Buckets**, depending on the
   UI version) and click **Create Bucket**. Name: `sag-wagon`. Defaults are fine.
2. In the bucket, **Create Scope**: `sag`.
3. In scope `sag`, **Create Collection** three times: `guides`, `requests`, `dispatches`.

## 3. Load the guides

1. **Data Tools > Import**, choose bucket `sag-wagon`, scope `sag`, collection `guides`.
2. Upload `SagWagon/Resources/guides.json` (a JSON list).
3. For the document key, use the field `_id` (`guide::...`). Do not generate UUIDs: the phone
   matches guides by ID.

Phones load the same guides from the app bundle on first launch, so this step only matters for
updating guides later. On conflict, the server copy wins.

## 4. App Services and App Endpoint

1. Go to **App Services** and click **Create App Service**. Choose the free tier and link it to the
   free cluster.
2. Open the App Service. Go to **App Endpoints > Create App Endpoint**.
3. Name: `sag-wagon`. **Linked Bucket**: `sag-wagon`. **Scope**: `sag`.
4. In **Linked Collections**, link `guides`, `requests`, `dispatches`. Do **not** link anything else.
5. Click **Create App Endpoint**. It initializes, then may show **Offline** (see step 8).

## 5. Access and validation functions

In the endpoint, go to **Security > Access and Validation**. For each collection, click it, replace
the editor contents with the file below, and click **Save**:

| Collection | Paste |
|---|---|
| `guides` | `appservices/guides.js` |
| `requests` | `appservices/requests.js` |
| `dispatches` | `appservices/dispatches.js` |

Use the **Test Function** panel to try a document as each user (see `docs/ai-dlc/decisions.md`,
D-010, for the role name format result).

## 6. Role and users

1. **Security > App Roles > Create App Role**. Name: `sag`. Admin Channels: `sag` on `requests`
   and on `dispatches`. Save.
2. **Security > App Users > Create App User**, three times:

| User | Password | Role | Admin channels |
|---|---|---|---|
| `rider1` | choose one | none | `rider-rider1` on `requests` and `dispatches` |
| `rider2` | choose one | none | `rider-rider2` on `requests` and `dispatches` |
| `sag1` | choose one | `sag` | none (comes from the role) |

Everyone can read `guides` through the public channel `!` set by the guides function.

Save the passwords in a password manager and in the git-ignored `appservices/.env` (copy
`appservices/.env.example`). Never commit them.

## 7. Connection URL

1. Endpoint > **Connect > Connect via Couchbase Lite**. Next to **Public Connection**, click
   **Copy**. It looks like `wss://xxxx.apps.cloud.couchbase.com:4984/sag-wagon`.
2. Copy `SagWagon/Resources/AppConfig.example.plist` to `SagWagon/Resources/AppConfig.plist`
   (git-ignored) and paste the URL into `EndpointURL`.
3. For the scripts, put the same URL with `https` instead of `wss` in `appservices/.env`.
4. In the app: Settings > user name `rider1` (iPhone) or `sag1` (Simulator, role SAG dispatch) >
   Password > **Sign in and sync**.

## 8. Resume if Offline

App Services > your App Service > **App Endpoints** > `sag-wagon` > **Resume App Endpoint**.
If the whole cluster or App Service is paused (72 hours idle), resume it from its own page first.

## 9. Check it

```sh
cp appservices/.env.example appservices/.env   # fill in URL and passwords
./scripts/test-access-rules.sh
```

All lines should say PASS.

## 10. After the event

```sh
./scripts/purge-event-data.sh
```

Deletes every request and dispatch through `sag1` (deletions sync to phones). See the script for the
Query statements that also remove tombstones.
