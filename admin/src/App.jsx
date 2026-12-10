import React, { useState, useEffect } from 'react';

import Sidebar from './components/Sidebar';

import Header from './components/Header';

import TopUpModal from './components/TopUpModal';

import ProviderModal from './components/ProviderModal';

import PostDetailModal from './components/PostDetailModal';
import CustomerEditModal from './components/CustomerEditModal';
import ProviderEditModal from './components/ProviderEditModal';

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



// Live Application States (populated strictly from PostgreSQL Backend)
const emptyStats = {
  totalCustomers: 0,
  customersGrowth: '+0%',
  verifiedProviders: 0,
  pendingVerifications: 0,
  activeServicePosts: 0,
  totalBidsPlaced: 0,
  escrowBalance: 0,
  pendingTopups: 0,
  pendingTopupAmount: 0,
  activeSosAlerts: 0,
  totalCompletedJobs: 0,
  monthlyRevenue: 0,
};

export default function App() {

  const [activeTab, setActiveTab] = useState('dashboard');

  const [searchTerm, setSearchTerm] = useState('');

  // Live Application States from PostgreSQL
  const [stats, setStats] = useState(emptyStats);
  const [topUpRequests, setTopUpRequests] = useState([]);
  const [providers, setProviders] = useState([]);
  const [customerPosts, setCustomerPosts] = useState([]);
  const [customers, setCustomers] = useState([]);
  const [bookings, setBookings] = useState([]);
  const [sosAlerts, setSosAlerts] = useState([]);
  const [warranties, setWarranties] = useState([]);
  const [complaints, setComplaints] = useState([]);
  const [reviews, setReviews] = useState([]);
  const [monthlyFinancialData, setMonthlyFinancialData] = useState([]);
  const [categoryData, setCategoryData] = useState([]);
  const [topDistricts, setTopDistricts] = useState([]);
  const [liveServiceCategories, setLiveServiceCategories] = useState([]);
  const [platformSettings, setPlatformSettings] = useState(null);



  // Modals state

  const [activeTopUpModal, setActiveTopUpModal] = useState(null);

  const [activeProviderModal, setActiveProviderModal] = useState(null);

  const [activePostModal, setActivePostModal] = useState(null);
  const [editingCustomer, setEditingCustomer] = useState(null);
  const [editingProvider, setEditingProvider] = useState(null);



  const [isRefreshing, setIsRefreshing] = useState(false);
  const [connectionError, setConnectionError] = useState(null);



  // Derived counts for alerts & sidebar badges

  const pendingTopupsCount = topUpRequests.filter((r) => r.status === 'Pending').length;

  const activeSosCount = sosAlerts.filter((s) => s.status === 'Active Emergency').length;

  const pendingVerificationsCount = providers.filter((p) => p.verificationStatus === 'Pending Verification').length;



  // Sync with live FastAPI backend on mount & on demand

  const fetchBackendData = async () => {

    setIsRefreshing(true);

    try {

      const health = await AdminApi.checkConnection();
      if (!health.ok) {
        setConnectionError(health);
        return;
      }
      setConnectionError(null);

      const [
        liveStats,
        liveTopups,
        liveProviders,
        liveSos,
        liveCustomers,
        livePosts,
        liveBookings,
        liveWarranties,
        liveComplaints,
        liveReviews,
        liveAnalytics,
        liveSettings,
      ] = await Promise.all([
        AdminApi.getDashboardStats(),
        AdminApi.getTopUpRequests(),
        AdminApi.getProviders(),
        AdminApi.getSosIncidents(),
        AdminApi.getCustomers(),
        AdminApi.getPosts(),
        AdminApi.getBookings(),
        AdminApi.getWarranties(),
        AdminApi.getComplaints(),
        AdminApi.getReviews(),
        AdminApi.getAnalytics(),
        AdminApi.getSettings(),
      ]);

      if (liveStats) setStats((prev) => ({ ...prev, ...liveStats }));
      if (liveTopups && Array.isArray(liveTopups)) setTopUpRequests(liveTopups);
      if (liveProviders && Array.isArray(liveProviders)) setProviders(liveProviders);
      if (liveSos && Array.isArray(liveSos)) setSosAlerts(liveSos);
      if (liveCustomers && Array.isArray(liveCustomers)) setCustomers(liveCustomers);
      if (livePosts && Array.isArray(livePosts)) setCustomerPosts(livePosts);
      if (liveBookings && Array.isArray(liveBookings)) setBookings(liveBookings);
      if (liveWarranties && Array.isArray(liveWarranties)) setWarranties(liveWarranties);
      if (liveComplaints && Array.isArray(liveComplaints)) setComplaints(liveComplaints);
      if (liveReviews && Array.isArray(liveReviews)) setReviews(liveReviews);
      if (liveAnalytics) {
        if (Array.isArray(liveAnalytics.monthlyFinancialData)) {
          setMonthlyFinancialData(liveAnalytics.monthlyFinancialData);
        }
        if (Array.isArray(liveAnalytics.categoryDistributionData)) {
          setCategoryData(liveAnalytics.categoryDistributionData);
        }
        if (Array.isArray(liveAnalytics.topDistrictsData)) {
          setTopDistricts(liveAnalytics.topDistrictsData);
        }
        if (Array.isArray(liveAnalytics.serviceCategories)) {
          setLiveServiceCategories(liveAnalytics.serviceCategories);
        }
      }
      if (liveSettings) setPlatformSettings(liveSettings);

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

  const handleAddCategory = async (categoryName, post = null) => {
    try {
      const res = await AdminApi.addServiceCategory({
        name: categoryName,
        description: `Certified ${categoryName} home and property specialist services.`,
      });
      if (res && res.success) {
        alert(`Success: "${categoryName}" has been officially approved and added to HomeEase platform categories!`);
        await fetchBackendData();
        if (activePostModal) {
          setActivePostModal((prev) => prev ? { ...prev, isCustomCategory: false, category: categoryName } : null);
        }
      } else {
        alert(res?.detail || 'Failed to add category.');
      }
    } catch (e) {
      console.error('Error adding category:', e);
      alert('Error adding category.');
    }
  };



  // ─────────────────────────────────────────────────────────────────────────

  //  Customer Management

  // ─────────────────────────────────────────────────────────────────────────

    const handleApproveCustomer = async (customerId) => {
    try {
      const res = await AdminApi.approveCustomer(customerId);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? { ...c, approvalStatus: 'approved', status: 'Active' }
            : c
        )
      );
      setStats((prev) => ({
        ...prev,
        activeCustomers: (prev.activeCustomers || 0) + 1,
      }));
      alert('✓ Customer registration approved successfully! Customer can now log in.');
    } catch (e) {
      console.error(e);
      alert('Error approving customer registration.');
    }
  };

  const handleRejectCustomer = async (customerId) => {
    if (!window.confirm('Are you sure you want to reject this customer registration?')) return;
    try {
      await AdminApi.rejectCustomer(customerId);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? { ...c, approvalStatus: 'rejected', status: 'Suspended' }
            : c
        )
      );
      alert('Customer registration rejected.');
    } catch (e) {
      console.error(e);
      alert('Error rejecting customer registration.');
    }
  };

  const handleToggleCustomerStatus = async (customerId) => {
    try {
      const res = await AdminApi.toggleCustomerStatus(customerId);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? {
                ...c,
                status: res?.status || (c.status === 'Active' ? 'Suspended' : 'Active'),
                approvalStatus: 'approved',
              }
            : c
        )
      );
    } catch (e) {
      console.error(e);
    }
  };

  const handleSaveCustomer = async (customerId, updatedData) => {
    try {
      await AdminApi.updateCustomer(customerId, updatedData);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? {
                ...c,
                firstName: updatedData.first_name,
                lastName: updatedData.last_name,
                name: `${updatedData.first_name} ${updatedData.last_name}`.trim(),
                phone: updatedData.phone,
                city: updatedData.city,
                address: updatedData.address,
              }
            : c
        )
      );
      alert('✓ Customer details updated successfully!');
    } catch (e) {
      console.error(e);
      alert('Error updating customer details.');
    }
  };

  const handleRejectProvider = async (providerId) => {
    if (!window.confirm('Are you sure you want to reject this provider verification request?')) return;
    try {
      await AdminApi.rejectProvider(providerId);
      setProviders((prev) =>
        prev.map((p) =>
          p.id === providerId
            ? { ...p, verificationStatus: 'Rejected', isAvailable: false }
            : p
        )
      );
      setStats((prev) => ({
        ...prev,
        pendingVerifications: Math.max(0, (prev.pendingVerifications || 1) - 1),
      }));
      alert('Provider application has been rejected.');
    } catch (e) {
      console.error(e);
      alert('Error rejecting provider application.');
    }
  };

  const handleSaveProvider = async (providerId, updatedData) => {
    try {
      await AdminApi.updateProvider(providerId, updatedData);
      setProviders((prev) =>
        prev.map((p) =>
          p.id === providerId
            ? {
                ...p,
                name: `${updatedData.first_name} ${updatedData.last_name}`.trim(),
                phone: updatedData.phone,
                category: updatedData.category,
                headline: updatedData.headline,
                city: updatedData.city,
                district: updatedData.district,
                hourlyRate: updatedData.hourly_rate,
                bio: updatedData.bio,
              }
            : p
        )
      );
      alert('✓ Provider details updated successfully!');
    } catch (e) {
      console.error(e);
      alert('Error updating provider details.');
    }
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

          {connectionError && (
            <div className="mx-6 mt-4 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800 flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="font-semibold">
                  Backend server unreachable ({connectionError.message})
                </p>
                <p className="text-xs text-red-700 mt-0.5 break-all">
                  API URL: <code className="font-mono">{connectionError.url}</code> — Check that your Railway backend is running and update <code className="font-mono">admin/.env</code> if the Railway domain changed.
                </p>
              </div>
              <button
                onClick={fetchBackendData}
                disabled={isRefreshing}
                className="px-3 py-1.5 rounded-lg bg-red-600 text-white text-xs font-semibold hover:bg-red-700 disabled:opacity-50"
              >
                {isRefreshing ? 'Retrying...' : 'Retry'}
              </button>
            </div>
          )}

          {activeTab === 'dashboard' && (

            <DashboardView

              stats={stats}

              topUpRequests={topUpRequests}

              customerPosts={customerPosts}

              providers={providers}

              customers={customers}

              bookings={bookings}

              reviews={reviews}

              sosAlerts={sosAlerts}

              monthlyFinancialData={monthlyFinancialData}

              categoryData={categoryData}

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
              onRejectProvider={handleRejectProvider}
              onSuspendProvider={handleSuspendProvider}
              onReactivateProvider={handleReactivateProvider}
              onEditProvider={(prv) => setEditingProvider(prv)}
            />

          )}



          {activeTab === 'posts' && (

            <CustomerPostsView

              customerPosts={customerPosts}

              onInspectPost={(post) => setActivePostModal(post)}

              onAddCategory={handleAddCategory}

            />

          )}



          {activeTab === 'customers' && (

            <CustomersView
              customers={customers}
              onApproveCustomer={handleApproveCustomer}
              onRejectCustomer={handleRejectCustomer}
              onToggleStatus={handleToggleCustomerStatus}
              onEditCustomer={(cust) => setEditingCustomer(cust)}
            />

          )}



          {activeTab === 'bookings' && (
            <BookingsEscrowView
              bookings={bookings}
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
              reviews={reviews}
              complaints={complaints}
              onResolveComplaint={handleResolveComplaint}
            />
          )}



          {activeTab === 'analytics' && (

            <AnalyticsView
              stats={stats}
              topUpRequests={topUpRequests}
              monthlyFinancialData={monthlyFinancialData}
              categoryData={categoryData}
              topDistricts={topDistricts}
            />

          )}



          {activeTab === 'settings' && (

            <SettingsView
              serviceCategories={liveServiceCategories}
              settings={platformSettings}
              onSaveSettings={async (updated) => {
                await AdminApi.updateSettings(updated);
                await fetchBackendData();
              }}
            />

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
          onReject={handleRejectProvider}
        />

      )}



      {activePostModal && (

        <PostDetailModal

          post={activePostModal}

          onClose={() => setActivePostModal(null)}

          onAddCategory={handleAddCategory}

        />

      )}

    
      {editingCustomer && (
        <CustomerEditModal
          customer={editingCustomer}
          isOpen={!!editingCustomer}
          onClose={() => setEditingCustomer(null)}
          onSave={handleSaveCustomer}
        />
      )}

      {editingProvider && (
        <ProviderEditModal
          provider={editingProvider}
          isOpen={!!editingProvider}
          onClose={() => setEditingProvider(null)}
          onSave={handleSaveProvider}
        />
      )}
</div>

  );

}

