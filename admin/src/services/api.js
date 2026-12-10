// HomeEase Admin Web API Client
// Connects React Dashboard directly to the FastAPI Backend (supports VITE_API_BASE_URL for Railway)

export const API_BASE = (
  import.meta.env.VITE_API_BASE_URL ||
  'https://homeease-production-95bf7e91.up.railway.app/api/v1/admin'
).replace(/\/+$/, '');

export const AdminApi = {
  async checkConnection() {
    try {
      const res = await fetch(`${API_BASE}/dashboard/stats`);
      if (res.ok) return { ok: true, status: res.status, url: API_BASE };
      let detail = `HTTP ${res.status}`;
      try {
        const body = await res.json();
        if (body?.message) detail = `HTTP ${res.status} — ${body.message}`;
        else if (body?.detail) detail = `HTTP ${res.status} — ${body.detail}`;
      } catch (_) {}
      return { ok: false, status: res.status, message: detail, url: API_BASE };
    } catch (e) {
      return {
        ok: false,
        status: 0,
        message: e?.message || 'Unable to reach backend server',
        url: API_BASE,
      };
    }
  },

  // 1. Dashboard live overview stats
  async getDashboardStats() {
    try {
      const res = await fetch(`${API_BASE}/dashboard/stats`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Backend offline, using fallback stats:', e);
    }
    return null;
  },

  // 2. Wallet Top-Up Requests
  async getTopUpRequests(statusFilter = null) {
    try {
      const url = statusFilter ? `${API_BASE}/topups?status_filter=${statusFilter}` : `${API_BASE}/topups`;
      const res = await fetch(url);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Backend offline, using local topups:', e);
    }
    return null;
  },

  // 3. Approve Top-Up Request (Credits Provider Wallet)
  async approveTopUp(topupId, notes = '') {
    try {
      const res = await fetch(`${API_BASE}/topups/${topupId}/approve`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ approved_by: 'Admin (Pasan)', notes }),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error approving top-up:', e);
    }
    return null;
  },

  // 4. Reject Top-Up Request
  async rejectTopUp(topupId, reason) {
    try {
      const res = await fetch(`${API_BASE}/topups/${topupId}/reject`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ reason }),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error rejecting top-up:', e);
    }
    return null;
  },

  // 5. Providers & KYC
  async getProviders() {
    try {
      const res = await fetch(`${API_BASE}/providers`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Backend offline, using local providers:', e);
    }
    return null;
  },

  async verifyProvider(providerId, status = 'Verified') {
    try {
      const res = await fetch(`${API_BASE}/providers/${providerId}/verify`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ status }),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error verifying provider:', e);
    }
    return null;
  },

  // 6. SOS Emergency Alerts
  async getSosIncidents() {
    try {
      const res = await fetch(`${API_BASE}/sos`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Backend offline, using local SOS alerts:', e);
    }
    return null;
  },

  async resolveSos(sosId) {
    try {
      const res = await fetch(`${API_BASE}/sos/${sosId}/resolve`, {
        method: 'POST',
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error resolving SOS:', e);
    }
    return null;
  },

  // 7. Customers & Posts
  async getCustomers() {
    try {
      const res = await fetch(`${API_BASE}/customers`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching customers:', e);
    }
    return null;
  },

  async getPosts() {
    try {
      const res = await fetch(`${API_BASE}/posts`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching posts:', e);
    }
    return null;
  },

  async deletePost(postId) {
    try {
      const res = await fetch(`${API_BASE}/posts/${postId}`, {
        method: 'DELETE',
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error deleting post:', e);
    }
    return null;
  },

  // 8. Bookings & Escrow
  async getBookings() {
    try {
      const res = await fetch(`${API_BASE}/bookings`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching bookings:', e);
    }
    return null;
  },

  async releaseEscrow(bookingId) {
    try {
      const res = await fetch(`${API_BASE}/bookings/${bookingId}/release-escrow`, {
        method: 'POST',
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error releasing escrow:', e);
    }
    return null;
  },

  // 9. Warranties
  async getWarranties() {
    try {
      const res = await fetch(`${API_BASE}/warranties`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching warranties:', e);
    }
    return null;
  },

  // 10. Complaints & Disputes
  async getComplaints() {
    try {
      const res = await fetch(`${API_BASE}/complaints`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching complaints:', e);
    }
    return null;
  },

  async resolveComplaint(complaintId, resolutionNotes = '') {
    try {
      const res = await fetch(`${API_BASE}/complaints/${complaintId}/resolve`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ resolution_notes: resolutionNotes }),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error resolving complaint:', e);
    }
    return null;
  },

  // Customer approval & management
  async approveCustomer(customerId) {
    try {
      const res = await fetch(`${API_BASE}/customers/${customerId}/approve`, { method: 'POST' });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error approving customer:', e);
    }
    return null;
  },

  async rejectCustomer(customerId) {
    try {
      const res = await fetch(`${API_BASE}/customers/${customerId}/reject`, { method: 'POST' });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error rejecting customer:', e);
    }
    return null;
  },

  async toggleCustomerStatus(customerId) {
    try {
      const res = await fetch(`${API_BASE}/customers/${customerId}/toggle-status`, { method: 'POST' });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error toggling customer status:', e);
    }
    return null;
  },

  async updateCustomer(customerId, data) {
    try {
      const res = await fetch(`${API_BASE}/customers/${customerId}`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error updating customer:', e);
    }
    return null;
  },

  // Provider rejection, suspension, reactivate & update
  async rejectProvider(providerId) {
    try {
      const res = await fetch(`${API_BASE}/providers/${providerId}/reject`, { method: 'POST' });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error rejecting provider:', e);
    }
    return null;
  },

  async suspendProvider(providerId) {
    try {
      const res = await fetch(`${API_BASE}/providers/${providerId}/suspend`, { method: 'POST' });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error suspending provider:', e);
    }
    return null;
  },

  async reactivateProvider(providerId) {
    try {
      const res = await fetch(`${API_BASE}/providers/${providerId}/reactivate`, { method: 'POST' });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error reactivating provider:', e);
    }
    return null;
  },

  async updateProvider(providerId, data) {
    try {
      const res = await fetch(`${API_BASE}/providers/${providerId}`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error updating provider:', e);
    }
    return null;
  },

  // Escrow Refund
  async refundEscrow(bookingId) {
    try {
      const res = await fetch(`${API_BASE}/bookings/${bookingId}/refund-escrow`, { method: 'POST' });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error refunding escrow:', e);
    }
    return null;
  },

  // 11. Platform Settings
  async getSettings() {
    try {
      const res = await fetch(`${API_BASE}/settings`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching platform settings:', e);
    }
    return null;
  },

  async updateSettings(settings) {
    try {
      const res = await fetch(`${API_BASE}/settings`, {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(settings),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error updating settings:', e);
    }
    return null;
  },
  // 12. Custom Category Requests (from customer "Other" option in Add Post)
  async getCategoryRequests() {
    try {
      const res = await fetch(`${API_BASE}/category-requests`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching category requests:', e);
    }
    return [];
  },

  async addServiceCategory(payload) {
    try {
      const res = await fetch(`${API_BASE}/categories/add`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error adding service category:', e);
    }
    return null;
  },

  async approveCategoryRequest(requestId, payload = {}) {
    try {
      const res = await fetch(`${API_BASE}/category-requests/${requestId}/approve`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      if (res.ok) return await res.json();
    } catch (e) {
      console.error('[AdminApi] Error approving category request:', e);
    }
    return null;
  },

  // 13. Live Analytics & Aggregated Charts from PostgreSQL
  async getAnalytics() {
    try {
      const res = await fetch(`${API_BASE}/analytics`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching analytics:', e);
    }
    return null;
  },

  // 14. Customer Ratings & Feedback (provider_reviews)
  async getReviews() {
    try {
      const res = await fetch(`${API_BASE}/reviews`);
      if (res.ok) return await res.json();
    } catch (e) {
      console.warn('[AdminApi] Error fetching reviews:', e);
    }
    return [];
  },
};
