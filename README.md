# HomeEase — Complete Production-Ready Backend API & Database

Welcome to the **HomeEase Backend API**, a production-grade asynchronous RESTful service built with **Python 3.11+**, **FastAPI**, **SQLAlchemy 2.0**, **Pydantic v2**, and **Supabase (PostgreSQL)**.

Designed specifically for on-demand home service booking and caregiver management in Sri Lanka, this backend powers all core operations, reverse marketplace auctions, escrow payments, digital warranties, SOS safety emergency alerts, and provider auto-reassignment.

---

## 🛠️ Architecture & Technology Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Python 3.11+ FastAPI (Async / Await) |
| **Database & Auth** | Supabase (PostgreSQL + PostGIS + Supabase Storage + JWT Auth) |
| **ORM & Database Driver** | SQLAlchemy v2.0 Async (`asyncpg` for PostgreSQL / `aiosqlite` for local dev) |
| **Data Validation** | Pydantic v2 Schemas & Settings |
| **Security** | Role-Based Access Control (`CUSTOMER`, `SERVICE_PROVIDER`, `CAREGIVER`, `ADMIN`), bcrypt password hashing, HTTP Bearer tokens |
| **Integrations** | Google Maps Platform API (Distance / Geocoding), FCM Push Notifications, PayHere Escrow Hold Engine |

---

## 📁 Repository Structure

```text
Backend/
├── app/
│   ├── api/
│   │   └── v1/
│   │       ├── endpoints/
│   │       │   ├── admin.py                  # Module 8: Admin Dashboard & Analytics
│   │       │   ├── auth.py                   # Module 1: Auth & Document Verification Queue
│   │       │   ├── bookings.py               # Module 2: Instant Booking & Provider Check-In/Out
│   │       │   ├── escrow.py                 # Module 4: Escrow Payment Protection System
│   │       │   ├── maintenance_passport.py   # Module 5: Digital Warranty & Maintenance Passport
│   │       │   ├── marketplace.py            # Module 3: Reverse Marketplace & AI Quote Ranking
│   │       │   └── sos.py                    # Module 6: In-App SOS Emergency Protection
│   │       └── router.py
│   ├── core/
│   │   ├── config.py                         # Settings & Environment Variables
│   │   ├── database.py                       # Async SQLAlchemy Session Engine
│   │   └── security.py                       # Password hashing & JWT Token Manager
│   ├── models/                               # SQLAlchemy ORM Models
│   │   ├── booking.py
│   │   ├── escrow.py
│   │   ├── inbox.py
│   │   ├── marketplace.py
│   │   ├── provider.py
│   │   ├── sos.py
│   │   ├── user.py
│   │   └── warranty.py
│   ├── schemas/                              # Pydantic v2 Models & Schemas
│   ├── services/                             # Core Domain & AI Business Logic
│   │   ├── ai_ranking.py                     # Heuristic AI Quote Ranking Formula
│   │   ├── escrow_service.py                 # 10% Fee Deduction & Payout Engine
│   │   ├── reassignment_service.py           # Smart Provider Auto-Reassignment
│   │   ├── sos_service.py                    # GPS Tracking & Emergency Alerts
│   │   └── warranty_service.py               # QR Token Generator & History Timeline
│   └── main.py                               # FastAPI Application Entry Point
├── database/
│   └── schema.sql                            # Complete Supabase PostgreSQL DDL Script
├── tests/
│   └── test_main.py                          # Async Pytest Suite
├── .env.example
├── requirements.txt
└── README.md
```

---

## 💡 Core Domain Modules Implemented

### 1. Authentication & RBAC (`/api/v1/auth`)
- Supports roles: `CUSTOMER`, `SERVICE_PROVIDER`, `CAREGIVER`, `ADMIN`.
- Document upload endpoint (`/upload-verification-docs`) for NIC/Police Reports putting providers in `PENDING_VERIFICATION` status until Admin approval.

### 2. Service Booking System (`/api/v1/bookings`)
- Instant booking requests, listing user bookings, status state machine (`REQUESTED` $\rightarrow$ `CONFIRMED` $\rightarrow$ `IN_PROGRESS` $\rightarrow$ `COMPLETED`).
- Provider Check-In (`POST /{id}/check-in`) and Check-Out (`POST /{id}/check-out`) with GPS snapshot & timestamps.

### 3. Innovation 1 — Reverse Marketplace & AI Quote Ranking (`/api/v1/marketplace`)
- Customers post open service requests; eligible nearby providers submit private bids.
- AI Ranking Endpoint (`POST /rank-quotes`) implements formula:
  $$\text{Rank Score} = w_1(\text{Rating}) + w_2(\text{Proximity}) - w_3(\text{Price}) + w_4(\text{Experience}) - w_5(\text{Response Time})$$

### 4. Innovation 4 — Escrow Payment Protection System (`/api/v1/escrow`)
- Booking Confirmed $\rightarrow$ Funds held in Escrow (`/hold`).
- Customer approves completion $\rightarrow$ 10% platform fee deducted and 90% payout released to provider (`/release`).
- Dispute endpoint (`/dispute`) freezes funds instantly for Admin review.

### 5. Innovation 2 — Digital Warranty & Home Maintenance Passport (`/api/v1/maintenance-passport`)
- Auto-generates Digital Warranty Pass with unique QR code verification token (`WARR-QR-...`).
- Maintenance History Endpoint (`/{address}/history`) returns complete chronological timeline of repairs, components replaced, costs, and providers for any home address.
- Expiring warranty scanning (`/warranty/expiring`).

### 6. Innovation 3 — In-App SOS Emergency Protection (`/api/v1/sos`)
- Endpoint (`POST /api/v1/sos/trigger`) logs GPS coordinates, flags active booking, dispatches emergency FCM notifications, and alerts Admin.

### 7. Innovation 5 — Smart Auto-Reassignment System
- When a provider cancels an accepted booking, an async engine scans nearby verified providers within the category and auto-dispatches assignment proposals.

### 8. Module 8 — Admin Dashboard API (`/api/v1/admin`)
- Real-time aggregated metrics: Active bookings, total revenue, platform earnings, verification queue count, active SOS emergency count, and dispute count.

---

## 🚀 Quickstart Guide

### 1. Install Dependencies
```bash
cd Backend
python -m venv venv
# On Windows:
venv\Scripts\activate
# On Linux/macOS:
source venv/bin/activate

pip install -r requirements.txt
```

### 2. Database Setup (Supabase / SQLite)
To run with PostgreSQL / Supabase, execute `database/schema.sql` inside your Supabase SQL Editor. Update `DATABASE_URL` in `.env`:
```env
DATABASE_URL="postgresql+asyncpg://postgres:[PASSWORD]@db.[REF].supabase.co:5432/postgres"
```

For zero-setup local testing, the server defaults to SQLite (`sqlite+aiosqlite:///./homeease.db`) and automatically creates all required tables on startup.

### 3. Run Development Server
```bash
python app/main.py
```
Or with Uvicorn:
```bash
uvicorn app.main:app --reload --port 8000
```
Interactive Swagger API documentation will be available at: **[http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs)**.

### 4. Run Test Suite
```bash
pytest -v
```
