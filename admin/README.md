# HomeEase Admin Web Dashboard

A complete, modern, and production-ready Admin Web Dashboard for **HomeEase: A Smart Digital Platform for On-Demand Home Service Booking and Management**.

Built with **React.js**, **Tailwind CSS**, **Lucide Icons**, and **Recharts**, designed to precisely match the customer mobile application's visual identity, color scheme, and architectural requirements outlined in the project proposal.

---

## 🎨 Design System & Color Palette
Directly synchronized with the customer mobile application (`caregiving/lib/main.dart` & `welcome_page.dart`):
- **Primary Theme Green**: `#1B4D3E` (Deep Forest Green)
- **Header Green**: `#2D6A4F` (Emerald Brand Green)
- **Mint Accent Green**: `#40916C`
- **Primary Text Navy**: `#1A3C5E` (Sri Lankan Trust Blue / Navy)
- **Subtext Slate**: `#8FA3B1` / `#64748B`
- **Background Slate**: `#F4F7FB`
- **Highlight Accents**:
  - Teal (`#2BAAAA`) — Home Cleaning & Quick Bookings
  - Cyan (`#00838F`) — Plumbing
  - Rose/Red (`#EF4444`) — In-App SOS Emergency & Electrician
  - Amber (`#E09000` / `#F59E0B`) — Wallet Top-ups & Carpenter
  - Emerald (`#38B27E`) — Home Nurse & Elderly Care

---

## 🚀 Key Functional Modules Implemented

### 1. 💼 Provider Wallet & Top-up Approval Workflow
- **Top-up Requests Queue**: Review deposit slips uploaded by service providers.
- **Deposit Slip Verification Modal**: Zoomable bank receipt preview, bank transfer reference verification, and bank details (Commercial Bank, Sampath Bank, Bank of Ceylon, HNB).
- **One-Click Approval**: Instantly adds credited funds to provider's in-app wallet balance and marks request Approved.
- **Rejection with Reason**: Captures rejection rationale (unreadable receipt, amount mismatch, duplicate ref) and logs audit notes.
- **Provider Wallet Balances Directory**: Live directory showing all providers' current balances, total jobs completed, platform commission deductions, and an admin tool for manual balance credits / bonus incentives.

### 2. 🛡️ Service Providers & Caregivers Verification
- Review KYC documentation: National Identity Card (NIC), Sri Lanka Police Clearance Certificate, SLMC Nurse / NVQ Level 4 Trade licenses.
- Account status management: Approve, Suspend (with dispute reason), or Re-activate.
- Filter by Caregivers vs Tradesmen / Technicians and Sri Lankan districts (Kurunegala, Colombo, Kandy, Gampaha).

### 3. 📝 Customer Service Posts (Reverse Marketplace Bidding)
- Inspection of customer demand postings (Issue description, location, preferred date/time, customer budget, diagnostic photos).
- Real-time review of provider quotations and reverse bids submitted.
- Spam post moderation and deletion.

### 4. 👥 Customer Management
- Complete customer registry with Sri Lankan address details.
- Configured emergency contacts linked to the In-App SOS safety protocol.
- Lifetime booking counts and spending totals.

### 5. 🤝 Bookings & Escrow Payment Protection
- Real-time booking lifecycle tracking: Requested ➔ Confirmed ➔ Provider Checked-In ➔ In Progress ➔ Completed.
- Escrow custody management: Holding funds until customer confirms satisfaction.
- Manual admin release, dispute refunds, and Smart Auto-Reassignment trigger for delayed providers.

### 6. 🚨 In-App SOS Emergency Protection Console
- 24/7 command center with live pulsing audio-visual alerts.
- Live GPS coordinates display with one-click Google Maps tracking.
- Pre-configured emergency contacts SMS broadcast verification.
- Direct speed-dial shortcuts to **Sri Lanka Police (119)** and **Suwa Seriya Ambulance (1990)**.
- Dispatch field supervisor action and incident resolution logging.

### 7. 📜 Digital Warranty & Home Maintenance Passport Audit
- Inspection of cryptographic digital warranties issued upon completed repairs.
- Replaced parts log, warranty expiry countdown, and tamper-proof QR code strings.

### 8. ⚖️ Disputes & Complaints Handling
- Customer grievance management with escrow holding during investigations.
- Settlement console to arbitrate disputes, refund customers, or issue provider warnings.

### 9. 📊 Analytics & Interactive Graph Charts
- **Recharts Area Chart**: Escrow Volume vs Net Platform Commissions over time.
- **Recharts Bar Chart**: Monthly Provider Wallet Top-Up Pipeline.
- **Recharts Bar Chart**: Gross value distribution across all 10 service categories.
- **Regional Heatmap**: Geographic job breakdown across Colombo, Kurunegala, Kandy, and Gampaha.

### 10. ⚙️ Platform Governance Settings
- Commission fee rate configuration (10%).
- Minimum wallet top-up limit (LKR 1,000).
- Escrow auto-release holding window (48 hours).
- Auto-reassignment timer (15 minutes).

---

## 🛠️ How to Run the Admin Dashboard

```bash
# Navigate to the admin folder
cd admin

# Install dependencies (already installed)
npm install

# Start the Vite development server
npm run dev

# Build for production
npm run build
```
