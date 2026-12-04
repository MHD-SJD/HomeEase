# Provider frontend: offline workflow

No backend or customer-app files were changed. `FRONTEND_DEMO_MODE` remains true
by default, so quotes, approvals and payments can be demonstrated locally.

## Local data

Posts, customer inquiries, accepted jobs, photos, work notes/tasks, invoice drafts,
warranties and payment results are stored on this device. Web uses IndexedDB;
native builds use an application-support database file. App restarts restore that
state. Clearing browser site data or uninstalling the app removes local data.
Keep the same web origin/port to use the same local database. There is no cloud
sync or backup. Storage failures show an in-app message and retain queued writes
for retry on the next update.

## Photos and time

Before starting work, arrive and add a real Before Work photo from camera or
gallery. Selected images are decoded/validated and stored as bytes; temporary
picker paths are not used for persistence. Tap a thumbnail to preview it. Remove
unneeded photos before invoicing; Before Work evidence is locked after starting.
New post portfolio photos also use the real picker. Images are requested at up
to 1600 pixels/75% quality and limited to 4 MB each. Camera support depends on
the device/browser; desktop users can choose gallery. iOS permission messages
are configured. Android lost selections are recovered when reopening the job.

Work duration is calculated from persisted start/end timestamps, so leaving the
page or backgrounding the app does not add fake minutes or lose elapsed time.
Complete Work freezes duration before opening the invoice page.

## Invoices and payments

The agreed amount stays unchanged. Additional labour must have a non-negative
amount and a reason when charged; materials require a name, positive unit price
and whole positive quantity. No sample part prices are automatically charged.
Invoice drafts save locally. Once sent, an invoice is read-only.

The visible stages are Work completed / Invoice pending → Invoice sent /
Awaiting payment → Paid. Recording payment requires an existing invoice and only
works once. Test customer payment supports Cash, Online and Card Pay; it records
a local result and does not process a real payment.

## Scheduling

Jobs' calendar icon opens the schedule and completed/cancelled history. Existing
overlaps are displayed; accepting or rescheduling a conflicting visit is blocked.
Open a job's menu to reschedule a future visit before departing or cancel an
active job. Both changes require a reason and are retained locally. Rescheduling
does not claim to obtain customer approval or send a notification.

Legacy visits without a usable time cannot be checked for overlaps. A visit with
only one time uses a two-hour scheduling window. Mobile/browser camera hardware
still needs testing on the intended device; automated tests validate selected
image bytes, persistence and UI flow without opening a real camera.
