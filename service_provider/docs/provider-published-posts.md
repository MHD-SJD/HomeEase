# Published service posts — frontend testing flow

The default `FRONTEND_DEMO_MODE=true` uses local sample data. No customer or
backend application changes are required. Posts, inquiries, work records, photos,
invoices and drafts are now saved on this device across app restarts.

1. Open **Services → My Posts → Publish Post**. Enter your service details,
   coverage, price, inclusions and sample photos. Published posts can be edited,
   paused and deleted locally.
2. On an active post select **Test: add customer inquiry**. The inquiry references
   that exact post and includes sample problem details, photos and a visit date.
3. Open **Services → Inquiries**, review the problem and select **Review & Send
   Quote**. The quote stores the price, proposed date/time, duration and warranty.
4. The inquiry stays **Quotation Sent** until **Test: customer approves** or
   **Test: customer declines** is selected. These controls only simulate the
   customer app and are hidden outside testing mode.
5. Customer approval shows **Accept job & open work**. Customer approval alone
   does not add an approved provider job. Provider acceptance creates one shared
   order and adds it to **Jobs → Approved**. Repeated acceptance is prevented.
6. Continue through the existing work page: On my way → Arrived → required
   Before Work photo → Start Work → optional During/After photos → Complete Work
   → Invoice + Warranty. The accepted quotation price, schedule, work description
   and warranty duration are carried forward.
7. The existing invoice page supports additional labour/materials, warranty and
   the Cash/Online/Card settlement simulation. Camera/gallery selections now save
   actual images locally with preview/delete controls. Media is not uploaded to a
   backend. Payment controls do not notify customers or charge a card.

The inquiry filters separate New, Pending approval, Needs acceptance, Accepted
jobs and Declined. Declined inquiries cannot be accepted or quoted again.
