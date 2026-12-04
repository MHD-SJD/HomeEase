# 🛠️ HomeEase - Service Provider Mobile Application & Backend Specification

> **Flutter Client Application & Complete Backend Integration Guide**  
> Designed for On-Demand Home Service Professionals (Technicians, Electricians, Plumbers, AC Specialists).

---

## 📌 1. Project Overview

The **HomeEase Service Provider App** is a full-featured Flutter mobile application that empowers service professionals to manage their daily jobs, emergency immediate requests, customer bookings, time tracking, digital warranty certificates, and final itemized invoices.

This repository currently contains the **complete frontend UI/UX and service layer**. This document outlines the existing frontend features and provides a detailed **Backend Development Specification** for the backend engineering team (Database schemas, REST API endpoints, and payload formats).

## Customer Messaging

The provider app includes a Messages tab for customer conversations. Messages are persisted by the unified backend and refreshed while a conversation is open. The authenticated API is available under both `/api` and `/api/v1`:

- `POST /messages/conversations` — customers create or retrieve a conversation using `provider_profile_id`.
- `GET /messages/conversations` — list conversations for the authenticated customer or provider.
- `GET /messages/conversations/{conversation_id}` — read the latest messages and mark incoming messages as read.
- `POST /messages/conversations/{conversation_id}` — send a message with a `content` field (up to 2,000 characters).

Only the customer and the linked service provider can access a conversation.

---

## 🚀 2. Frontend Features Already Implemented

### 1️⃣ Authentication & 6-Step Multi-Stage KYC Verification
- **Login & Signup**: Email/password authentication with forgot password and profile management.
- **Provider KYC Verification**:
  - **Step 1: Personal Details**: Full name, NIC/Passport number, phone, DOB, profile picture.
  - **Step 2: Identity Documents**: Front & back photos of Government ID / Driving License.
  - **Step 3: Address Details**: Street address, city, district, postal code, billing proof.
  - **Step 4: Service Skills & Trade**: Primary skill, trade license/NVQ certification, years of experience.
  - **Step 5: Bank Details**: Account holder name, bank name, branch, account number for payouts.
  - **Step 6: KYC Review & Submission**: Full summary review before submitting for admin approval.
  - **Verified Profile**: Badge and verification status cards (`Pending`, `Under Review`, `Approved / Verified`).

### 2️⃣ Home Dashboard & Work Controls
- **Provider Status Toggle**: Instant Online / Offline availability switch.
- **⚡ Immediate / Emergency Works Toggle**:
  - Providers can turn **ACTIVE** or **OFF** their availability for on-demand immediate jobs.
  - Live count badge showing pending immediate orders (e.g. `⚡ 2 Immediate`).
- **Dashboard Stat Metric Cards**:
  - **Today's Jobs**: Scheduled visits for today.
  - **Upcoming Bookings**: Forward confirmed appointments.
  - **Total Completed**: Cumulative delivered orders count.
  - **My Earnings**: Available payout balance with withdrawal overview.
- **Service Requests Section**:
  - Displays today's jobs and immediate orders requiring provider response.

### 3️⃣ Scheduling & Booking Calendar System
- **24-Hour Day Schedule Timeline Grid (`DayCalendarSchedulePage`)**:
  - Full 24-hour vertical timeline with 30-minute dashed reference lines.
  - Current-time live red indicator line.
  - Time-block cards displaying scheduled jobs, pending quotes, and completed visits.
- **Month Calendar Dialog (`BookingMonthCalendarDialog`)**:
  - Compact Monday–Sunday monthly calendar grid.
  - Visual status color indicators:
    - 🟢 **Free / Available**: Days with open slots.
    - ⚪ **Busy**: Days with confirmed jobs.
    - 🟩 **Selected**: Active selected date.
  - Tapping any date opens the full 24-hour day timeline for that specific day.
- **Time Slot Categorization**:
  - `Morning Slot`: 08:00 AM – 12:00 PM (උදෑසන)
  - `Afternoon Slot`: 12:00 PM – 04:00 PM (දහවල්)
  - `Evening Slot`: 04:00 PM – 07:00 PM (සවස)
  - `Night Slot`: 07:00 PM – 11:00 PM (රාත්‍රී)

### 4️⃣ Customer Orders & Quotations
- **Order Lifecycle States**:
  - `Pending Request` ➔ `Accepted` ➔ `In-Progress` ➔ `Completed` (or `Declined`).
- **Custom Quotation Submission (`SubmitQuotationPage`)**:
  - Estimated Labor Cost + Materials / Hardware Cost.
  - Estimated duration (hours) and quotation notes sent to customer for approval.

### 5️⃣ On-Site Job Execution & Live Tracking (`JobDetailsPage`)
- **📍 Location Check-in**:
  - When technician arrives at customer location, clicking `📍 I Have Arrived & Check-in at Location` transitions status to `In-Progress` and triggers work tracking.
- **⏱️ Live Work Stopwatch / Timer**:
  - Animated live session card with pulsating indicator and real-time elapsed timer (`HH:MM:SS`).
  - Records job start timestamp.
- **📸 Multi-Stage Photo Evidence Upload**:
  - Upload photos anytime during work:
    - 📷 `Before Work` (Initial inspection & baseline state)
    - 📸 `During Work` (In-progress repairs and component replacements)
    - ✅ `After Work` (Completed installation and cleanup)
  - Visual preview cards with category badges, timestamps, and removal option.
- **📋 Itemized Work Checklist (List-by-list entries)**:
  - Add completed tasks one by one (`#1`, `#2`, `#3`...).
  - Quick-suggestion chips based on service type (e.g., for AC: *Cleaned filters*, *Gas refill 450g*, *Capacitor test*).
- **📝 Job Completion Notes**:
  - Technician observations, recommendations, and test results.

### 6️⃣ Digital E-Warranty Certificate (`WarrantyGeneratorPage`)
- Triggered upon completing work:
  - **Client Name** & **Order Reference**.
  - **Issued On Date**: Completion date.
  - **Valid Time Period Duration**: Selectable chips (1 Month, 3 Months, 6 Months, 12 Months, 24 Months).
  - **Valid Until Date**: Automatically calculated in real-time (`Issued Date + Duration`).
  - **Editable Legal Terms & Conditions**: Multiline field with one-tap preset templates (*Comprehensive*, *Standard Labor*, *Plumbing Leak-Proof*, *Electrical*).
  - **Covered Tasks & Replaced Hardware**: Pre-populated from completed checklist and replaced components.
  - **Digital Verification Seal**: Authenticated digital certificate card with QR code badge.

### 7️⃣ Final Job Invoice & Billing (`FinalInvoicePage`)
- **Base Estimate Price**: Pre-loaded from original quotation/booking.
- **Additional Charges (Above Estimate)**:
  - Toggle switch for unforeseen extra work.
  - Amount input + Reason explanation (e.g. *Wall drilling & extra 1 hr labor*).
  - Quick chips for common extra fees.
- **Replaced Hardware / Parts Pricing**:
  - Itemized table with Part Name, Unit Price ($), and Quantity.
  - Option to add new parts dynamically.
  - Calculates Total Parts Cost.
- **Grand Total Calculation**:
  $$\text{Grand Total} = \text{Base Estimate} + \text{Additional Charges} + \text{Parts Total}$$
- **Payment Method Selection**:
  - `Cash Payment`
  - `In-App Online Payment`
  - `Bank Transfer`
- **`Finish Order` Action**:
  - Saves invoice record, updates order status to `Completed`, updates total earnings balance, and smoothly returns to the **Home Page**.

---

## 🗄️ 3. Backend Database Architecture (Suggested ERD)

Below are the primary relational / NoSQL models needed in the backend:

### 1. `providers` (User / Technician Profile)
```json
{
  "_id": "PROV-1001",
  "name": "Alex Perera",
  "email": "alex@example.com",
  "phone": "+94 77 123 4567",
  "passwordHash": "$2b$12$...",
  "primaryTrade": "AC Maintenance & Electrical",
  "experienceYears": 5,
  "isOnline": true,
  "isImmediateWorkActive": true,
  "kycStatus": "approved", // "draft" | "submitted" | "approved" | "rejected"
  "rating": 4.9,
  "completedJobsCount": 55,
  "earningsBalance": 1375.00,
  "createdAt": "2026-01-15T08:00:00Z"
}
```

### 2. `kyc_records`
```json
{
  "_id": "KYC-PROV-1001",
  "providerId": "PROV-1001",
  "fullName": "Alex Perera",
  "nicNumber": "199428901234",
  "dob": "1994-10-14",
  "idDocumentFrontUrl": "https://cdn.homeease.lk/kyc/front_1001.jpg",
  "idDocumentBackUrl": "https://cdn.homeease.lk/kyc/back_1001.jpg",
  "streetAddress": "42 Maple Street",
  "city": "Colombo",
  "district": "Colombo",
  "postalCode": "00300",
  "bankName": "Commercial Bank",
  "bankBranch": "Kollupitiya",
  "accountNumber": "8001234567",
  "accountHolderName": "Alex Perera",
  "status": "approved",
  "submittedAt": "2026-01-16T10:00:00Z"
}
```

### 3. `orders` (Service Requests & Bookings)
```json
{
  "_id": "ORD-103",
  "providerId": "PROV-1001",
  "clientName": "Emily Watson",
  "clientPhone": "+1 (555) 456-7890",
  "clientAddress": "88 Rosewood Lane",
  "serviceType": "AC Maintenance & Gas Refill",
  "description": "Living room AC unit is blowing ambient air and making a low humming noise.",
  "time": "Today, 04:30 PM",
  "scheduledDate": "2026-11-01T16:30:00Z",
  "timePeriod": "Evening",
  "amount": "$209.00",
  "status": "completed", // "pending" | "accepted" | "inProgress" | "completed" | "declined"
  "isImmediate": false,
  "workStartTime": "2026-11-01T16:45:00Z",
  "completedAt": "2026-11-01T17:45:00Z",
  "evidencePhotos": [
    "[Before Work] BEFORE_IMG_102.jpg",
    "[During Work] PROGRESS_IMG_103.jpg",
    "[After Work] AFTER_IMG_104.jpg"
  ],
  "completedTasks": [
    "Cleaned indoor filter & cooling coils",
    "Refilled R410A refrigerant gas (450g)",
    "Replaced 45uF motor capacitor"
  ],
  "completionNotes": "Unit tested cold at 18C. Good airflow."
}
```

### 4. `warranties`
```json
{
  "_id": "WAR-833481",
  "orderId": "ORD-103",
  "providerId": "PROV-1001",
  "clientName": "Emily Watson",
  "serviceType": "AC Maintenance & Gas Refill",
  "warrantyDurationMonths": 6,
  "issuedDate": "2026-11-01T17:45:00Z",
  "expiryDate": "2027-05-01T17:45:00Z",
  "partsReplaced": [
    "45uF Motor Run Capacitor",
    "Refrigerant Flare Nut Seals"
  ],
  "coveredTasks": [
    "Cleaned indoor filter & cooling coils",
    "Refilled R410A refrigerant gas (450g)"
  ],
  "terms": "Comprehensive warranty covering both replaced hardware parts and technician labor. Free follow-up inspection provided."
}
```

### 5. `invoices`
```json
{
  "_id": "INV-ORD-103-921245",
  "orderId": "ORD-103",
  "providerId": "PROV-1001",
  "clientName": "Emily Watson",
  "serviceType": "AC Maintenance & Gas Refill",
  "baseEstimatePrice": 152.00,
  "additionalLaborCost": 0.00,
  "additionalCostReason": "",
  "partsItems": [
    { "name": "45uF Motor Run Capacitor", "price": 45.00, "quantity": 1, "total": 45.00 },
    { "name": "Refrigerant Flare Nut Seals", "price": 12.00, "quantity": 1, "total": 12.00 }
  ],
  "partsTotal": 57.00,
  "grandTotal": 209.00,
  "paymentMethod": "Cash Payment",
  "warrantyId": "WAR-833481",
  "warrantyDuration": "6 Months",
  "notes": "Thank you for trusting our service.",
  "createdAt": "2026-11-01T17:50:00Z"
}
```

---

## 📡 4. Backend REST API Endpoints Specification

Base URL: `http://localhost:5000/api` (or configured via `API_BASE_URL` environment variable).

### 🔐 A. Authentication & Provider Profile
| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `POST` | `/auth/login` | Provider login (returns JWT token & user profile) |
| `POST` | `/auth/register` | New service provider registration |
| `POST` | `/auth/logout` | Invalidate token / session |
| `POST` | `/auth/change-password` | Update account password |
| `GET`  | `/provider/profile` | Get current logged-in provider details |
| `PATCH`| `/provider/online-status` | Toggle online/offline status (`{ "isOnline": true/false }`) |
| `GET`  | `/provider/earnings` | Return earnings summary and payout history |

### 🪪 B. KYC Verification
| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET`  | `/kyc` | Get existing KYC draft or approved profile |
| `POST` | `/kyc/draft` | Save intermediate KYC step data |
| `POST` | `/kyc/submit` | Final submission for verification |
| `POST` | `/kyc/documents/upload`| Multipart file upload for NIC / Driving License / Proof of Billing |

### 📦 C. Orders & Bookings
| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET`  | `/orders` | Fetch provider orders (filters: `?status=pending,accepted&date=YYYY-MM-DD`) |
| `GET`  | `/orders/:id` | Get single order details with client info |
| `POST` | `/orders/:id/accept` | Accept booking |
| `POST` | `/orders/:id/decline`| Decline booking with reason (`{ "reason": "..." }`) |
| `PATCH`| `/orders/:id` | Update status (`OrderStatus: inProgress`) & check-in time |
| `POST` | `/orders/:id/quotation`| Submit custom quotation (`laborCost`, `materialsCost`, `estimatedHours`, `notes`) |
| `POST` | `/orders/:id/complete` | Complete order with notes & evidence photos |

### 🛡️ D. Digital Warranty & Invoicing
| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `POST` | `/orders/:id/warranty` | Save generated E-Warranty certificate |
| `GET`  | `/orders/:id/warranty` | Fetch E-Warranty certificate by Order ID |
| `POST` | `/orders/:id/invoice`  | Save final invoice with parts breakdown & grand total |
| `GET`  | `/orders/:id/invoice`  | Fetch invoice by Order ID |

---

## 💻 5. How to Run the Flutter Client Against Your Backend

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd service_provider
   ```

2. **Install Flutter packages**:
   ```bash
   flutter pub get
   ```

3. **Run connected to local backend**:
   - For Android Emulator (10.0.2.2 points to your computer's localhost):
     ```bash
     flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
     ```
   - For iOS Simulator / Web / Desktop:
     ```bash
     flutter run --dart-define=API_BASE_URL=http://localhost:5000/api
     ```

*(Note: In `lib/services/api_config.dart`, `enableMockFallback` is enabled by default. If your backend is offline, the app uses built-in mock responses so you can inspect the full workflow immediately).*
