# Firebase data and staff operations

## Published content

`content/app` is a public document matching `assets/content.json`. Only an authenticated account with the `staff: true` custom claim can write it through the client SDK. The document contains announcements, events, sermons, ministry information, the address, service times, provider links and privacy notice. Keep this document comfortably below Firestore's document size limit; for the church MVP it replaces several small collection queries.

Content uses `{"en":"...","es":"..."}` for translated text. Event times use ISO 8601 with an explicit offset, e.g. `2026-11-08T08:30:00-08:00`. The UI converts to the device time zone. Use `registrationUrl` for the existing external registration system. A sermon uses an 11-character YouTube `videoId`. Unknown URLs should be empty rather than invented.

`links` fields: `website`, `giving`, `maps`, `groups`, `live`, `channel`, `contact`, `connection`, `kidsCheckIn`, `privacy`. The app requires HTTPS and opens provider flows in the external browser. Content editors are trusted to enter the church's approved provider URLs.

## Forms

Each client generates a random request ID and reuses it on retry. All writes include the anonymous/staff Auth `uid`, `language`, `consent: true`, and a Firestore server `createdAt` timestamp.

| Collection | Extra fields | Read access |
| --- | --- | --- |
| `prayerRequests` | `text` (10–2000), `name` (0–80), `isPrivate` (boolean) | Private: `pastoral` claim. Shared: `pastoral` or `staff` claim. |
| `visitRequests` | `name` (2–80), `contact` (5–160), `message` (2–2000) | `staff` claim |
| `deletionRequests` | `contact` (5–160) | `staff` claim |

Submitters cannot read/list the inbox. A retry can change only the server timestamp; it cannot alter the original request or its privacy choice. Staff can add internal fields such as `status`, `reviewedAt` and `handledBy` in Console. A successful form receipt means Firestore acknowledged the write, not that a staff member has read it or that email was delivered.

## Roles and Console access

Custom claims govern client access. Set them only from the Admin SDK using project-owner credentials. The included `claims.cjs` tool merges the selected claim into existing claims. App users cannot grant themselves a role. Pastoral access does not automatically imply content-management access; grant both claims only when intended.

Firebase Console uses Google Cloud IAM, which is separate from app claims. Do not give general church staff broad Console IAM access to a database containing private prayers. IAM Console users with database viewer/editor rights can bypass client rules. Under the MVP's Console-based review workflow, restrict database Console access to trusted pastoral administrators, or introduce an approved restricted review workflow before giving other staff database access. The app cannot enforce Firestore client rules against Console administrators.

## Broadcast notifications

Enable FCM for the registered app. On iOS, enable Push Notifications in the Runner target and upload an APNs authentication key to Firebase. The app asks permission after the user enables notifications, subscribes to `boundless-broadcast`, displays foreground message notices and handles notification taps for `screen=events` or `screen=sermons`. Subscription opt-out is implemented. No FCM server key is stored in the client.

Use Firebase Console's notification composer to send a notification payload to the topic. Data-only background push processing and granular category preferences are outside the broadcast MVP. This build does not auto-send email; visits and prayer requests go to the corresponding inbox for staff review. If email alerts are required, configure a church-approved server-side extension separately and validate that it does not expose private prayer text.

## Deletion and retention

Deletion requests are staff review tasks. Verify the requester, delete the relevant Auth identity and personal Firestore records with a trusted admin workflow, and record completion under the church's approved retention policy. Clearing local demo data has no effect on server data. Do not place financial or child records in this database.

## Security checks

`npm run test:rules` runs 20 cases against the local Firestore emulator, covering role checks, malicious fields, consent, oversized data, private/shared reads, visitor enumeration and duplicate retries. App Check, spam prevention, IAM review and physical-device attestation must be configured and tested in the church-owned project. No availability, production scale or service-level claim is made from these emulator tests.
