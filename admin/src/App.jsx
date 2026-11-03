import React, { useState, useEffect } from 'react';
import Sidebar from './components/Sidebar';
import Header from './components/Header';
import TopUpModal from './components/TopUpModal';
import ProviderModal from './components/ProviderModal';
import PostDetailModal from './components/PostDetailModal';
import { AdminApi } from './services/api';

// Views
import DashboardView from './views/DashboardView';
import WalletTopUpView from './views/WalletTopUpView';
import ProvidersView from './views/ProvidersView';
import CustomerPostsView from './views/CustomerPostsView';
import CustomersView from './views/CustomersView';
import BookingsEscrowView from './views/BookingsEscrowView';
import SosEmergencyView from './views/SosEmergencyView';
import WarrantyPassportView from './views/WarrantyPassportView';
import ComplaintsView from './views/ComplaintsView';
import AnalyticsView from './views/AnalyticsView';
import SettingsView from './views/SettingsView';

// Data
import {
  initialStats,
  serviceCategories,
  initialTopUpRequests,
  initialProviders,
  initialCustomerPosts,
  initialBookings,
  initialCustomers,
  initialSosAlerts,
  initialWarranties,
  initialComplaints,
  monthlyFinancialChartData,
  categoryDistributionData,
  topDistrictsData,
} from './data/mockData';

export default function App() {
  const [activeTab, setActiveTab] = useState('dashboard');
  const [searchTerm, setSearchTerm] = useState('');

  // Live Application States
  const [stats, setStats] = useState(initialStats);
  const [topUpRequests, setTopUpRequests] = useState(initialTopUpRequests);
  const [providers, setProviders] = useState(initialProviders);
  const [customerPosts, setCustomerPosts] = useState(initialCustomerPosts);
  const [customers, setCustomers] = useState(initialCustomers);
  const [bookings, setBookings] = useState(initialBookings);
  const [sosAlerts, setSosAlerts] = useState(initialSosAlerts);
  const [warranties, setWarranties] = useState(initialWarranties);
  const [complaints, setComplaints] = useState(initialComplaints);

  // Modals state
  const [activeTopUpModal, setActiveTopUpModal] = useState(null);
  const [activeProviderModal, setActiveProviderModal] = useState(null);
  const [activePostModal, setActivePostModal] = useState(null);

  const [isRefreshing, setIsRefreshing] = useState(false);

  // Derived counts for alerts & sidebar badges
  const pendingTopupsCount = topUpRequests.filter((r) => r.status === 'Pending').length;
  const activeSosCount = sosAlerts.filter((s) => s.status === 'Active Emergency').length;
  const pendingVerificationsCount = providers.filter((p) => p.verificationStatus === 'Pending Verification').length;

  // Sync with live FastAPI backend on mount & on demand
  const fetchBackendData = async () => {
    setIsRefreshing(true);
    try {
      const [liveStats, liveTopups, liveProviders, liveSos, liveCustomers, livePosts, liveBookings] =
        await Promise.all([
          AdminApi.getDashboardStats(),
          AdminApi.getTopUpRequests(),
          AdminApi.getProviders(),
          AdminApi.getSosIncidents(),
          AdminApi.getCustomers(),
          AdminApi.getPosts(),
          AdminApi.getBookings(),
        ]);

      if (liveStats) setStats((prev) => ({ ...prev, ...liveStats }));
      if (liveTopups && liveTopups.length > 0) setTopUpRequests(liveTopups);
      if (liveProviders && liveProviders.length > 0) setProviders(liveProviders);
      if (liveSos && liveSos.length > 0) setSosAlerts(liveSos);
      if (liveCustomers && liveCustomers.length > 0) setCustomers(liveCustomers);
      if (livePosts && livePosts.length > 0) setCustomerPosts(livePosts);
      if (liveBookings && liveBookings.length > 0) setBookings(liveBookings);
    } catch (e) {
      console.warn('Backend sync error:', e);
    } finally {
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchBackendData();
  }, []);

  // ─────────────────────────────────────────────────────────────────────────
  //  Wallet Top-Up Approvals Workflow (User's primary feature request)
  // ─────────────────────────────────────────────────────────────────────────
  const handleApproveTopUp = async (requestId) => {
    const req = topUpRequests.find((r) => r.id === requestId);
    if (!req) return;

    // Send approve request to live backend
    await AdminApi.approveTopUp(requestId, 'Approved via Admin Dashboard');

    // 1. Update Top-up request record
    const updatedRequests = topUpRequests.map((r) => {
      if (r.id === requestId) {
        return {
          ...r,
          status: 'Approved',
          approvedAt: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
          approvedBy: 'Admin (Pasan)',
        };
      }
      return r;
    });
    setTopUpRequests(updatedRequests);

    // 2. Credit the provider's wallet balance
    const updatedProviders = providers.map((p) => {
      if (p.id === req.providerId || p.name === req.providerName) {
        return {
          ...p,
          walletBalance: (p.walletBalance || 0) + req.amount,
        };
      }
      return p;
    });
    setProviders(updatedProviders);

    // 3. Update top-up stats
    setStats((prev) => ({
      ...prev,
      pendingTopups: Math.max(0, prev.pendingTopups - 1),
      pendingTopupAmount: Math.max(0, prev.pendingTopupAmount - req.amount),
    }));

    alert(`✓ Approved! LKR ${req.amount.toLocaleString()} has been credited to ${req.providerName}'s in-app wallet balance.`);
  };

  const handleRejectTopUp = async (requestId, reason) => {
    const req = topUpRequests.find((r) => r.id === requestId);
    if (!req) return;

    // Send reject request to live backend
    await AdminApi.rejectTopUp(requestId, reason);

    const updatedRequests = topUpRequests.map((r) => {
      if (r.id === requestId) {
        return {
          ...r,
          status: 'Rejected',
          rejectionReason: reason,
          rejectedAt: new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }),
          rejectedBy: 'Admin (Pasan)',
        };
      }
      return r;
    });
    setTopUpRequests(updatedRequests);

    setStats((prev) => ({
      ...prev,
      pendingTopups: Math.max(0, prev.pendingTopups - 1),
      pendingTopupAmount: Math.max(0, prev.pendingTopupAmount - req.amount),
    }));

    alert(`Top-up request ${requestId} has been rejected with reason: "${reason}".`);
  };

  const handleManualCredit = (providerId, amount, reason) => {
    const updatedProviders = providers.map((p) => {
      if (p.id === providerId) {
        return {
          ...p,
          walletBalance: (p.walletBalance || 0) + amount,
        };
      }
      return p;
    });
    setProviders(updatedProviders);

    // Add record to topUpRequests
    const targetProv = providers.find((p) => p.id === providerId);
    const newReq = {
      id: `TOP-MAN-${Math.floor(1000 + Math.random() * 9000)}`,
      providerId: providerId,
      providerName: targetProv?.name || 'Service Provider',
      providerPhone: targetProv?.phone || '',
      category: targetProv?.category || 'General',
      avatar: targetProv?.avatar || '',
      amount: amount,
      requestedAt: 'Just Now',
      paymentMethod: 'Manual Admin Adjustment',
      bankName: 'Admin Direct Credit',
      accountNumber: 'N/A',
      referenceNumber: `ADM-${Date.now().toString().slice(-6)}`,
      slipUrl: 'https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?w=600',
      slipFileName: 'admin_audit_voucher.pdf',
      currentWalletBalance: targetProv?.walletBalance || 0,
      status: 'Approved',
      approvedAt: 'Just Now',
      approvedBy: 'Admin (Pasan)',
      notes: reason,
    };
    setTopUpRequests([newReq, ...topUpRequests]);
  };

  // ─────────────────────────────────────────────────────────────────────────
  //  Provider Verification Handlers
  // ─────────────────────────────────────────────────────────────────────────
  const handleVerifyProvider = async (providerId) => {
    await AdminApi.verifyProvider(providerId, 'Verified');
    setProviders((prev) =>
      prev.map((p) => (p.id === providerId ? { ...p, verificationStatus: 'Verified' } : p))
    );
    setStats((prev) => ({
      ...prev,
      verifiedProviders: prev.verifiedProviders + 1,
      pendingVerifications: Math.max(0, prev.pendingVerifications - 1),
    }));
    alert('✓ Provider successfully verified! Profile is now visible to customers in Sri Lanka.');
  };

  const handleSuspendProvider = async (providerId, reason) => {
    await AdminApi.verifyProvider(providerId, 'Suspended');
    setProviders((prev) =>
      prev.map((p) =>
        p.id === providerId
          ? { ...p, verificationStatus: 'Suspended', suspensionReason: reason, isOnline: false }
          : p
      )
    );
    alert('Provider account has been suspended.');
  };

  const handleReactivateProvider = async (providerId) => {
    await AdminApi.verifyProvider(providerId, 'Verified');
    setProviders((prev) =>
      prev.map((p) =>
        p.id === providerId
          ? { ...p, verificationStatus: 'Verified', suspensionReason: null, isOnline: true }
          : p
      )
    );
    alert('Provider account re-activated.');
  };

  // ─────────────────────────────────────────────────────────────────────────
  //  Customer Service Posts & Moderation
  // ─────────────────────────────────────────────────────────────────────────
  const handleDeletePost = async (postId) => {
    await AdminApi.deletePost(postId);
    setCustomerPosts((prev) => prev.filter((p) => p.id !== postId));
    setStats((prev) => ({
      ...prev,
      activeServicePosts: Math.max(0, prev.activeServicePosts - 1),
    }));
    alert(`Service post ${postId} has been removed.`);
  };

  // ─────────────────────────────────────────────────────────────────────────
  //  Customer Management
  // ─────────────────────────────────────────────────────────────────────────
  const handleToggleCustomerStatus = (customerId) => {
    setCustomers((prev) =>
      prev.map((c) =>
        c.id === customerId ? { ...c, status: c.status === 'Active' ? 'Suspended' : 'Active' } : c
      )
    );
  };

  // ─────────────────────────────────────────────────────────────────────────
  //  Escrow & Bookings Handlers
  // ─────────────────────────────────────────────────────────────────────────
  const handleReleaseEscrow = async (bookingId) => {
    await AdminApi.releaseEscrow(bookingId);
    setBookings((prev) =>
      prev.map((b) =>
        b.id === bookingId ? { ...b, escrowStatus: 'Released to Provider', bookingStatus: 'Completed' } : b
      )
    );
    alert(`Escrow funds for ${bookingId} released to the service provider.`);
  };

  const handleRefundCustomer = (bookingId) => {
    setBookings((prev) =>
      prev.map((b) =>
        b.id === bookingId ? { ...b, escrowStatus: 'Refunded to Customer', bookingStatus: 'Cancelled' } : b
      )
    );
    alert(`Escrow payment for ${bookingId} refunded to customer's account.`);
  };

  const handleAutoReassign = (bookingId) => {
    alert(`Initiating smart auto-reassignment for ${bookingId}. The nearest verified provider with matching skills and high ratings will be assigned.`);
  };

  // ─────────────────────────────────────────────────────────────────────────
  //  In-App SOS Emergency Handlers
  // ─────────────────────────────────────────────────────────────────────────
  const handleResolveSos = async (alertId) => {
    await AdminApi.resolveSos(alertId);
    setSosAlerts((prev) =>
      prev.map((s) => (s.id === alertId ? { ...s, status: 'Resolved' } : s))
    );
    setStats((prev) => ({
      ...prev,
      activeSosAlerts: Math.max(0, prev.activeSosAlerts - 1),
    }));
    alert(`Emergency incident ${alertId} marked as resolved. Incident report archived.`);
  };

  const handleDispatchSupport = (alertId) => {
    setSosAlerts((prev) =>
      prev.map((s) => (s.id === alertId ? { ...s, adminDispatched: true } : s))
    );
    alert('Support field supervisor dispatched to the location with emergency coordinates.');
  };

  // ─────────────────────────────────────────────────────────────────────────
  //  Complaints & Disputes
  // ─────────────────────────────────────────────────────────────────────────
  const handleResolveComplaint = async (complaintId, note) => {
    await AdminApi.resolveComplaint(complaintId, note);
    setComplaints((prev) =>
      prev.map((c) => (c.id === complaintId ? { ...c, status: 'Resolved', resolutionNote: note } : c))
    );
    alert(`Complaint ${complaintId} marked resolved.`);
  };

  return (
    <div className="flex h-screen bg-[#F4F7FB] overflow-hidden text-slate-800">
      {/* Left Sidebar */}
      <Sidebar
        activeTab={activeTab}
        setActiveTab={setActiveTab}
        pendingTopupsCount={pendingTopupsCount}
        activeSosCount={activeSosCount}
        pendingVerificationsCount={pendingVerificationsCount}
      />

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col h-full overflow-hidden">
        {/* Top Header */}
        <Header
          activeTab={activeTab}
          setActiveTab={setActiveTab}
          searchTerm={searchTerm}
          setSearchTerm={setSearchTerm}
          activeSosCount={activeSosCount}
          pendingTopupsCount={pendingTopupsCount}
          pendingVerificationsCount={pendingVerificationsCount}
          onRefresh={fetchBackendData}
          isRefreshing={isRefreshing}
        />

        {/* Dynamic View Body */}
        <main className="flex-1 overflow-y-auto">
          {activeTab === 'dashboard' && (
            <DashboardView
              stats={stats}
              topUpRequests={topUpRequests}
              customerPosts={customerPosts}
              providers={providers}
              sosAlerts={sosAlerts}
              monthlyFinancialData={monthlyFinancialChartData}
              categoryData={categoryDistributionData}
              onReviewTopUp={(req) => setActiveTopUpModal(req)}
              onInspectProvider={(prv) => setActiveProviderModal(prv)}
              onInspectPost={(post) => setActivePostModal(post)}
              setActiveTab={setActiveTab}
            />
          )}

          {activeTab === 'topups' && (
            <WalletTopUpView
              topUpRequests={topUpRequests}
              providers={providers}
              onReviewTopUp={(req) => setActiveTopUpModal(req)}
              onApproveTopUp={handleApproveTopUp}
              onRejectTopUp={handleRejectTopUp}
              onManualCredit={handleManualCredit}
            />
          )}

          {activeTab === 'providers' && (
            <ProvidersView
              providers={providers}
              onInspectProvider={(prv) => setActiveProviderModal(prv)}
              onVerifyProvider={handleVerifyProvider}
              onSuspendProvider={handleSuspendProvider}
              onReactivateProvider={handleReactivateProvider}
            />
          )}

          {activeTab === 'posts' && (
            <CustomerPostsView
              customerPosts={customerPosts}
              onInspectPost={(post) => setActivePostModal(post)}
              onDeletePost={handleDeletePost}
            />
          )}

          {activeTab === 'customers' && (
            <CustomersView
              customers={customers}
              onToggleStatus={handleToggleCustomerStatus}
            />
          )}

          {activeTab === 'bookings' && (
            <BookingsEscrowView
              bookings={bookings}
              onReleaseEscrow={handleReleaseEscrow}
              onRefundCustomer={handleRefundCustomer}
              onAutoReassign={handleAutoReassign}
            />
          )}

          {activeTab === 'sos' && (
            <SosEmergencyView
              sosAlerts={sosAlerts}
              onResolveSos={handleResolveSos}
              onDispatchSupport={handleDispatchSupport}
            />
          )}

          {activeTab === 'warranties' && (
            <WarrantyPassportView warranties={warranties} />
          )}

          {activeTab === 'complaints' && (
            <ComplaintsView
              complaints={complaints}
              onResolveComplaint={handleResolveComplaint}
            />
          )}

          {activeTab === 'analytics' && (
            <AnalyticsView
              monthlyFinancialData={monthlyFinancialChartData}
              categoryData={categoryDistributionData}
              topDistricts={topDistrictsData}
            />
          )}

          {activeTab === 'settings' && (
            <SettingsView serviceCategories={serviceCategories} />
          )}
        </main>
      </div>

      {/* Global Modals */}
      {activeTopUpModal && (
        <TopUpModal
          request={activeTopUpModal}
          onClose={() => setActiveTopUpModal(null)}
          onApprove={handleApproveTopUp}
          onReject={handleRejectTopUp}
        />
      )}

      {activeProviderModal && (
        <ProviderModal
          provider={activeProviderModal}
          onClose={() => setActiveProviderModal(null)}
          onVerify={handleVerifyProvider}
          onSuspend={handleSuspendProvider}
          onReactivate={handleReactivateProvider}
        />
      )}

      {activePostModal && (
        <PostDetailModal
          post={activePostModal}
          onClose={() => setActivePostModal(null)}
          onDeletePost={handleDeletePost}
        />
      )}
    </div>
  );
}
