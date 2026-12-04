# Provider quotation approval flow

## Current frontend testing mode

`ApiConfig.frontendDemoMode` defaults to `true`. Jobs uses five local customer
posts: three available, one pending quotation, and one approved job. Sending a
quotation updates local state without an API request. Pending cards have
explicit **Test: customer approves / declines** controls to simulate customer
decisions without changing the customer application. Dates are generated from
the current day on first use. Local changes are saved on this device across restarts.

OrderService also performs job status, travel, completion and warranty updates
locally in this mode, allowing the existing work/invoice screens to be tested
without waiting for localhost. Photos now use real camera/gallery selections and
local storage. Customer approval and payment controls remain testing simulations.
No shared backend files are changed.

To use the API later, run with `--dart-define=FRONTEND_DEMO_MODE=false`.
The test-only decision controls are hidden in API mode.

## API mode reference

The Jobs page reads customer posts from `GET /api/orders` (marketplace rows
with an `ORD-` order number). It reads the current provider profile ID from
`GET /api/provider/profile`, and checks that provider's own quotation using
`GET /api/requests/{requestId}/quotations`.

- Available: no quotation submitted by this provider.
- Pending: this provider's quotation is awaiting the customer decision.
- Not selected: this provider's quotation was rejected.
- Approved: confirmed or in-progress bookings from `GET /api/provider/jobs`.

Sending uses the existing `POST /api/orders/{requestId}/quotation` endpoint,
with `amount`, `notes`, and `estimatedHours`. A server-issued `quotationId` is
required before showing Pending. Failed sends do not create local approvals.
Duration, warranty and schedule proposal are included in the quotation note;
the current backend only persists these additional details as note text.

The customer app owns acceptance. Its existing acceptance route creates the
booking. The provider opens that actual booking ID, with the agreed price,
request date/time and work description. The provider has no approval action.
Alternative schedule proposals do not change the booked schedule automatically;
the current customer acceptance API uses the original request schedule.

Jobs refreshes on opening, returning from quotation/work pages, app resume,
manual refresh, and every 30 seconds while the route is current. Fetch failures
show an error and retain the last successful list. No sample posts or local
success fallback are used for this flow in API mode.

## Existing integration gaps outside this update

The shared backend currently has no `PATCH /api/orders/{id}` handler for the
provider travel/work updates used by `OrderService`. Those controls report a
save failure until the backend supports them. Before/during/after photo capture
and invoice/payment behavior in the existing work pages still require real
storage/payment integration. This update connects quotation approval to those
pages; it does not implement customer pages or modify the shared backend.

Backend ownership also needs review by its owner: the current profile/jobs
routes fall back to the first provider when the signed-in user's profile cannot
be found. The quotation UI matches quote ownership by the returned profile ID;
it cannot correct that server-side identity fallback.
