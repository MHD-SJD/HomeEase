import React from 'react';
import {
  Users,
  ShieldCheck,
  FileText,
  Wallet,
  ArrowUpRight,
  ChevronRight,
  TrendingUp,
  ShieldAlert,
  CalendarCheck,
  Star,
  UserCheck,
  CheckCircle2,
} from 'lucide-react';
import {
  AreaChart,
  Area,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
  Cell,
} from 'recharts';

export default function DashboardView({
  stats,
  topUpRequests = [],
  customerPosts = [],
  providers = [],
  customers = [],
  bookings = [],
  reviews = [],
  sosAlerts = [],
  monthlyFinancialData = [],
  categoryData = [],
  onReviewTopUp,
  onInspectProvider,
  onInspectPost,
  setActiveTab,
}) {
  const pendingTopups = topUpRequests.filter((r) => r.status === 'Pending');
  const pendingTopupSum = pendingTopups.reduce((acc, r) => acc + (Number(r.amount) || 0), 0);
  const pendingProviders = providers.filter((p) => p.verificationStatus === 'Pending Verification');
  const verifiedProvidersCount =
    providers.filter((p) => p.verificationStatus === 'Verified').length || stats.verifiedProviders || 0;
  const totalCustomersCount = customers.length || stats.totalCustomers || 0;
  const activeSos = sosAlerts.filter((s) => s.status === 'Active Emergency');

  const totalBookingsCount = bookings.length || stats.totalBookings || 0;
  const completedBookingsCount = bookings.filter(
    (b) => String(b.bookingStatus || b.status || '').toLowerCase() === 'completed'
  ).length;
  const activeBookingsCount = bookings.filter((b) =>
    ['requested', 'confirmed', 'in progress', 'provider quoted'].includes(
      String(b.bookingStatus || b.status || '').toLowerCase()
    )
  ).length;

  const avgRating =
    reviews.length > 0
      ? (reviews.reduce((sum, r) => sum + (Number(r.rating) || 0), 0) / reviews.length).toFixed(1)
      : '0.0';

  const leadingCategories = categoryData
    .slice(0, 2)
    .map((c) => (c.name && c.name.length > 18 ? `${c.name.slice(0, 17)}…` : c.name))
    .filter(Boolean)
    .join(' & ');

  const cleanCategoryData = categoryData.slice(0, 6).map((c) => ({
    ...c,
    shortName: c.name && c.name.length > 16 ? `${c.name.slice(0, 15)}…` : c.name,
  }));

  const COLORS = ['#2BAAAA', '#00838F', '#E53935', '#38B27E', '#6C63FF', '#E09000'];

  const statusPillClass = (status) => {
    const s = String(status || '').toLowerCase();
    if (s === 'completed' || s === 'verified') return 'bg-emerald-50 text-emerald-700 border-emerald-200';
    if (s === 'confirmed' || s === 'in progress') return 'bg-blue-50 text-blue-700 border-blue-200';
    if (s === 'cancelled' || s === 'rejected') return 'bg-rose-50 text-rose-700 border-rose-200';
    return 'bg-amber-50 text-amber-700 border-amber-200';
  };

  return (
    <div className="p-6 lg:p-8 space-y-6 max-w-7xl mx-auto">
      {/* Critical Active SOS Emergency Banner */}
      {activeSos.length > 0 && (
        <div className="p-4 rounded-2xl bg-gradient-to-r from-red-600 via-rose-600 to-red-700 text-white shadow-xl shadow-red-200 flex flex-col md:flex-row items-start md:items-center justify-between gap-4 border border-red-500">
          <div className="flex items-center space-x-3.5">
            <div className="p-2.5 bg-white/20 rounded-xl">
              <ShieldAlert className="w-6 h-6" />
            </div>
            <div>
              <div className="flex items-center space-x-2">
                <span className="px-2 py-0.5 rounded text-[10px] font-black uppercase bg-white text-red-700 tracking-wider">
                  URGENT SAFETY ALERT ({activeSos.length})
                </span>
                <span className="text-xs font-mono text-red-100">
                  {activeSos[0].triggeredAt || activeSos[0].timestamp || 'Just now'}
                </span>
              </div>
              <h3 className="text-base font-bold mt-0.5">
                SOS Activated: {activeSos[0].customerName || activeSos[0].triggeredBy || 'Customer'} in{' '}
                {activeSos[0].locationAddress || activeSos[0].location || 'Colombo'}
              </h3>
              <p className="text-xs text-red-100">
                Service: {activeSos[0].serviceTitle || 'Active Service'} • Provider:{' '}
                {activeSos[0].providerName || 'Assigned Provider'}
              </p>
            </div>
          </div>
          <button
            onClick={() => setActiveTab('sos')}
            className="px-5 py-2.5 bg-white text-red-700 hover:bg-red-50 font-bold rounded-xl text-xs shadow-lg transition flex items-center space-x-1.5 shrink-0"
          >
            <span>Open SOS Console</span>
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>
      )}

      {/* 1. Primary 4 KPI Cards — Full Platform Snapshot */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        {/* KPI 1: Bookings & Revenue */}
        <div
          onClick={() => setActiveTab('bookings')}
          className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md hover:border-emerald-300 transition cursor-pointer flex flex-col justify-between"
        >
          <div className="flex items-center justify-between mb-3">
            <span className="text-[11px] font-bold text-slate-400 uppercase tracking-wider">
              Bookings &amp; Revenue
            </span>
            <div className="p-2 rounded-xl bg-emerald-50 text-emerald-700 border border-emerald-200">
              <ShieldCheck className="w-4 h-4" />
            </div>
          </div>
          <div className="text-2xl font-black text-[#1B4D3E]">
            LKR {(stats.monthlyRevenue || stats.totalRevenue || 0).toLocaleString()}
          </div>
          <div className="flex items-center justify-between gap-2 mt-3 pt-2.5 border-t border-slate-100 text-xs">
            <span className="text-emerald-700 font-semibold flex items-center gap-1 truncate">
              <TrendingUp className="w-3.5 h-3.5 shrink-0" />
              {totalBookingsCount} Total • {completedBookingsCount} Done
            </span>
            <span className="text-slate-400 font-semibold shrink-0">View →</span>
          </div>
        </div>

        {/* KPI 2: Pending Wallet Top-Ups */}
        <div
          onClick={() => setActiveTab('topups')}
          className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md hover:border-amber-300 transition cursor-pointer flex flex-col justify-between"
        >
          <div className="flex items-center justify-between mb-3">
            <span className="text-[11px] font-bold text-slate-400 uppercase tracking-wider">
              Pending Top-Ups
            </span>
            <div className="p-2 rounded-xl bg-amber-50 text-amber-700 border border-amber-200">
              <Wallet className="w-4 h-4" />
            </div>
          </div>
          <div className="flex items-baseline gap-2">
            <span className="text-2xl font-black text-amber-600">{pendingTopups.length}</span>
            <span className="text-xs font-semibold text-slate-500 truncate">
              (LKR {pendingTopupSum.toLocaleString()})
            </span>
          </div>
          <div className="flex items-center justify-between gap-2 mt-3 pt-2.5 border-t border-slate-100 text-xs">
            <span className="text-slate-500 truncate">Awaiting approval</span>
            <span className="text-amber-700 font-bold flex items-center gap-0.5 shrink-0">
              Review <ArrowUpRight className="w-3.5 h-3.5" />
            </span>
          </div>
        </div>

        {/* KPI 3: Service Providers */}
        <div
          onClick={() => setActiveTab('providers')}
          className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md hover:border-blue-300 transition cursor-pointer flex flex-col justify-between"
        >
          <div className="flex items-center justify-between mb-3">
            <span className="text-[11px] font-bold text-slate-400 uppercase tracking-wider">
              Service Providers
            </span>
            <div className="p-2 rounded-xl bg-blue-50 text-blue-700 border border-blue-200">
              <UserCheck className="w-4 h-4" />
            </div>
          </div>
          <div className="flex items-baseline gap-2 flex-wrap">
            <span className="text-2xl font-black text-[#1A3C5E]">{verifiedProvidersCount}</span>
            <span className="text-xs font-semibold text-slate-500">Verified</span>
            {pendingProviders.length > 0 && (
              <span className="text-[11px] font-bold px-2 py-0.5 rounded-full bg-amber-100 text-amber-800">
                +{pendingProviders.length} Pending
              </span>
            )}
          </div>
          <div className="flex items-center justify-between gap-2 mt-3 pt-2.5 border-t border-slate-100 text-xs">
            <span className="text-slate-500 truncate">Total registered: {providers.length}</span>
            <span className="text-blue-700 font-bold flex items-center gap-0.5 shrink-0">
              Manage <ArrowUpRight className="w-3.5 h-3.5" />
            </span>
          </div>
        </div>

        {/* KPI 4: Customers & Active Posts */}
        <div
          onClick={() => setActiveTab('customers')}
          className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md hover:border-teal-300 transition cursor-pointer flex flex-col justify-between"
        >
          <div className="flex items-center justify-between mb-3">
            <span className="text-[11px] font-bold text-slate-400 uppercase tracking-wider">
              Customers &amp; Posts
            </span>
            <div className="p-2 rounded-xl bg-teal-50 text-teal-700 border border-teal-200">
              <Users className="w-4 h-4" />
            </div>
          </div>
          <div className="flex items-baseline gap-2">
            <span className="text-2xl font-black text-[#1A3C5E]">{totalCustomersCount}</span>
            <span className="text-xs font-semibold text-slate-500">Customers</span>
          </div>
          <div className="flex items-center justify-between gap-2 mt-3 pt-2.5 border-t border-slate-100 text-xs">
            <span className="text-teal-700 font-semibold truncate">
              {stats.activeServicePosts || customerPosts.length} Posts • {stats.totalBidsPlaced || 0} Quotes
            </span>
            <span className="text-teal-700 font-bold flex items-center gap-0.5 shrink-0">
              Open <ArrowUpRight className="w-3.5 h-3.5" />
            </span>
          </div>
        </div>
      </div>

      {/* 2. Platform Operations At-a-Glance Strip */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
        <button
          onClick={() => setActiveTab('providers')}
          className="px-4 py-3 rounded-xl bg-white border border-slate-200/90 hover:border-amber-300 transition flex items-center justify-between text-left"
        >
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="p-2 rounded-lg bg-amber-50 text-amber-600 shrink-0">
              <UserCheck className="w-4 h-4" />
            </div>
            <div className="min-w-0">
              <div className="text-[11px] text-slate-400 font-semibold truncate">KYC Approvals</div>
              <div className="text-sm font-black text-slate-800">{pendingProviders.length} Waiting</div>
            </div>
          </div>
          <ChevronRight className="w-4 h-4 text-slate-300 shrink-0" />
        </button>

        <button
          onClick={() => setActiveTab('bookings')}
          className="px-4 py-3 rounded-xl bg-white border border-slate-200/90 hover:border-blue-300 transition flex items-center justify-between text-left"
        >
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="p-2 rounded-lg bg-blue-50 text-blue-600 shrink-0">
              <CalendarCheck className="w-4 h-4" />
            </div>
            <div className="min-w-0">
              <div className="text-[11px] text-slate-400 font-semibold truncate">Active Bookings</div>
              <div className="text-sm font-black text-slate-800">{activeBookingsCount} Ongoing</div>
            </div>
          </div>
          <ChevronRight className="w-4 h-4 text-slate-300 shrink-0" />
        </button>

        <button
          onClick={() => setActiveTab('complaints')}
          className="px-4 py-3 rounded-xl bg-white border border-slate-200/90 hover:border-amber-300 transition flex items-center justify-between text-left"
        >
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="p-2 rounded-lg bg-amber-50 text-amber-500 shrink-0">
              <Star className="w-4 h-4" />
            </div>
            <div className="min-w-0">
              <div className="text-[11px] text-slate-400 font-semibold truncate">Platform Rating</div>
              <div className="text-sm font-black text-slate-800">
                {avgRating} ★ <span className="text-[11px] font-medium text-slate-400">({reviews.length})</span>
              </div>
            </div>
          </div>
          <ChevronRight className="w-4 h-4 text-slate-300 shrink-0" />
        </button>

        <button
          onClick={() => setActiveTab('sos')}
          className="px-4 py-3 rounded-xl bg-white border border-slate-200/90 hover:border-emerald-300 transition flex items-center justify-between text-left"
        >
          <div className="flex items-center gap-2.5 min-w-0">
            <div
              className={`p-2 rounded-lg shrink-0 ${
                activeSos.length > 0 ? 'bg-red-50 text-red-600' : 'bg-emerald-50 text-emerald-600'
              }`}
            >
              {activeSos.length > 0 ? <ShieldAlert className="w-4 h-4" /> : <CheckCircle2 className="w-4 h-4" />}
            </div>
            <div className="min-w-0">
              <div className="text-[11px] text-slate-400 font-semibold truncate">Safety Status</div>
              <div
                className={`text-sm font-black ${
                  activeSos.length > 0 ? 'text-red-600' : 'text-emerald-700'
                }`}
              >
                {activeSos.length > 0 ? `${activeSos.length} Active SOS` : 'All Clear'}
              </div>
            </div>
          </div>
          <ChevronRight className="w-4 h-4 text-slate-300 shrink-0" />
        </button>
      </div>

      {/* 3. Financial & Category Analytics Charts */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Chart 1: Booking Volume & Platform Revenue */}
        <div className="lg:col-span-2 p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 mb-5">
            <div>
              <h3 className="text-base font-bold text-[#1A3C5E]">Booking Volume &amp; Platform Revenue</h3>
              <p className="text-xs text-slate-400">Monthly booking volume vs platform commission (LKR)</p>
            </div>
            <div className="flex items-center space-x-3 text-xs">
              <span className="flex items-center gap-1.5 text-[#2D6A4F] font-semibold">
                <span className="w-2.5 h-2.5 rounded-full bg-[#2D6A4F]"></span> Booking Volume
              </span>
              <span className="flex items-center gap-1.5 text-teal-600 font-semibold">
                <span className="w-2.5 h-2.5 rounded-full bg-[#2BAAAA]"></span> Net Revenue
              </span>
            </div>
          </div>

          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={monthlyFinancialData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                <defs>
                  <linearGradient id="colorBookingVol" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#2D6A4F" stopOpacity={0.35} />
                    <stop offset="95%" stopColor="#2D6A4F" stopOpacity={0.0} />
                  </linearGradient>
                  <linearGradient id="colorRevenue" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#2BAAAA" stopOpacity={0.35} />
                    <stop offset="95%" stopColor="#2BAAAA" stopOpacity={0.0} />
                  </linearGradient>
                </defs>
                <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f1f5f9" />
                <XAxis dataKey="month" tick={{ fontSize: 11, fill: '#64748b' }} axisLine={false} tickLine={false} />
                <YAxis
                  tick={{ fontSize: 11, fill: '#64748b' }}
                  axisLine={false}
                  tickLine={false}
                  tickFormatter={(val) => `LKR ${(val / 1000).toFixed(0)}k`}
                />
                <Tooltip
                  formatter={(value, name) => [
                    `LKR ${Number(value).toLocaleString()}`,
                    name === 'escrowVolume' ? 'Booking Volume' : 'Revenue',
                  ]}
                  contentStyle={{
                    backgroundColor: '#ffffff',
                    borderRadius: '12px',
                    boxShadow: '0 10px 15px -3px rgba(0,0,0,0.1)',
                    border: '1px solid #e2e8f0',
                    fontSize: '12px',
                  }}
                />
                <Area
                  type="monotone"
                  dataKey="escrowVolume"
                  stroke="#2D6A4F"
                  strokeWidth={2.5}
                  fillOpacity={1}
                  fill="url(#colorBookingVol)"
                />
                <Area
                  type="monotone"
                  dataKey="revenue"
                  stroke="#2BAAAA"
                  strokeWidth={2}
                  fillOpacity={1}
                  fill="url(#colorRevenue)"
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Chart 2: Top Service Categories */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex flex-col justify-between">
          <div>
            <div className="flex items-center justify-between mb-4">
              <div>
                <h3 className="text-base font-bold text-[#1A3C5E]">Top Service Categories</h3>
                <p className="text-xs text-slate-400">Most requested trades &amp; services</p>
              </div>
              <span className="text-xs font-bold text-emerald-700 bg-emerald-50 px-2 py-0.5 rounded-full border border-emerald-200 shrink-0">
                {categoryData.length} Active
              </span>
            </div>

            <div className="h-56 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={cleanCategoryData} layout="vertical" margin={{ top: 5, right: 10, left: 4, bottom: 5 }}>
                  <CartesianGrid strokeDasharray="3 3" horizontal={false} stroke="#f1f5f9" />
                  <XAxis type="number" tick={{ fontSize: 10, fill: '#64748b' }} axisLine={false} tickLine={false} />
                  <YAxis
                    dataKey="shortName"
                    type="category"
                    tick={{ fontSize: 11, fill: '#1A3C5E', fontWeight: 500 }}
                    axisLine={false}
                    tickLine={false}
                    width={105}
                  />
                  <Tooltip
                    formatter={(val) => [`${val} jobs`, 'Volume']}
                    contentStyle={{
                      backgroundColor: '#ffffff',
                      borderRadius: '10px',
                      border: '1px solid #e2e8f0',
                      fontSize: '11px',
                    }}
                  />
                  <Bar dataKey="jobs" fill="#2D6A4F" radius={[0, 6, 6, 0]} barSize={18}>
                    {cleanCategoryData.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.color || COLORS[index % COLORS.length]} />
                    ))}
                  </Bar>
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>

          <div className="pt-3 border-t border-slate-100 flex items-center justify-between text-xs text-slate-500 gap-2">
            <span className="truncate">Top: {leadingCategories || '—'}</span>
            <button
              onClick={() => setActiveTab('analytics')}
              className="text-emerald-700 font-bold hover:underline cursor-pointer shrink-0"
            >
              Reports →
            </button>
          </div>
        </div>
      </div>

      {/* 4. Live Operations 2x2 Grid — Full Activity Visibility */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Queue 1: Pending Provider Verifications */}
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-2">
              <div className="p-1.5 rounded-lg bg-blue-50 text-blue-700">
                <UserCheck className="w-4 h-4" />
              </div>
              <h3 className="text-sm font-bold text-[#1A3C5E]">
                Pending Provider Verifications ({pendingProviders.length})
              </h3>
            </div>
            <button
              onClick={() => setActiveTab('providers')}
              className="text-xs font-bold text-emerald-700 hover:text-emerald-800 flex items-center gap-0.5"
            >
              <span>View All</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </button>
          </div>

          {pendingProviders.length > 0 ? (
            <div className="space-y-2.5">
              {pendingProviders.slice(0, 3).map((prv) => (
                <div
                  key={prv.id}
                  className="p-3 rounded-xl border border-slate-200 hover:border-blue-300 bg-slate-50/50 transition flex items-center justify-between gap-3"
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <span className="font-bold text-xs text-slate-800 truncate">{prv.name}</span>
                      <span className="text-[10px] px-1.5 py-0.5 rounded bg-slate-200 text-slate-700 font-medium shrink-0">
                        {prv.category || 'General'}
                      </span>
                    </div>
                    <p className="text-[11px] text-slate-500 truncate mt-0.5">
                      {prv.email} • {prv.city || prv.district || 'Sri Lanka'}
                    </p>
                  </div>
                  <button
                    onClick={() => onInspectProvider(prv)}
                    className="px-3 py-1.5 rounded-lg bg-[#1A3C5E] hover:bg-[#132d47] text-white text-xs font-bold shrink-0 transition"
                  >
                    Review
                  </button>
                </div>
              ))}
            </div>
          ) : (
            <div className="p-6 text-center rounded-xl bg-slate-50 border border-slate-100 text-xs text-slate-400">
              All service provider verifications are up to date.
            </div>
          )}
        </div>

        {/* Queue 2: Pending Wallet Top-Ups */}
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-2">
              <div className="p-1.5 rounded-lg bg-amber-50 text-amber-700">
                <Wallet className="w-4 h-4" />
              </div>
              <h3 className="text-sm font-bold text-[#1A3C5E]">
                Pending Top-Ups ({pendingTopups.length})
              </h3>
            </div>
            <button
              onClick={() => setActiveTab('topups')}
              className="text-xs font-bold text-emerald-700 hover:text-emerald-800 flex items-center gap-0.5"
            >
              <span>View All ({topUpRequests.length})</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </button>
          </div>

          {pendingTopups.length > 0 ? (
            <div className="space-y-2.5">
              {pendingTopups.slice(0, 3).map((req) => (
                <div
                  key={req.id}
                  className="p-3 rounded-xl border border-slate-200 hover:border-amber-300 bg-slate-50/50 transition flex items-center justify-between gap-3"
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-1.5">
                      <span className="font-bold text-xs text-slate-800 truncate">{req.providerName}</span>
                      <span className="text-[10px] px-1.5 py-0.5 rounded bg-slate-200 text-slate-700 font-medium shrink-0">
                        {req.category}
                      </span>
                    </div>
                    <p className="text-[11px] text-slate-500 truncate mt-0.5">
                      {req.paymentMethod || req.bankName || 'Wallet Top-Up'} •{' '}
                      <span className="font-mono">{req.referenceNumber}</span>
                    </p>
                  </div>
                  <div className="flex items-center gap-2.5 shrink-0">
                    <span className="text-xs font-black text-[#1B4D3E]">
                      LKR {(req.amount || 0).toLocaleString()}
                    </span>
                    <button
                      onClick={() => onReviewTopUp(req)}
                      className="px-3 py-1.5 rounded-lg bg-emerald-700 hover:bg-emerald-800 text-white text-xs font-bold transition"
                    >
                      Audit
                    </button>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <div className="p-6 text-center rounded-xl bg-slate-50 border border-slate-100 text-xs text-slate-400">
              No pending top-up requests at the moment.
            </div>
          )}
        </div>

        {/* Queue 3: Recent Bookings */}
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-2">
              <div className="p-1.5 rounded-lg bg-emerald-50 text-emerald-700">
                <CalendarCheck className="w-4 h-4" />
              </div>
              <h3 className="text-sm font-bold text-[#1A3C5E]">
                Recent Bookings ({totalBookingsCount})
              </h3>
            </div>
            <button
              onClick={() => setActiveTab('bookings')}
              className="text-xs font-bold text-emerald-700 hover:text-emerald-800 flex items-center gap-0.5"
            >
              <span>View All</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </button>
          </div>

          {bookings.length > 0 ? (
            <div className="space-y-2.5">
              {bookings.slice(0, 3).map((bk) => (
                <div
                  key={bk.id}
                  onClick={() => setActiveTab('bookings')}
                  className="p-3 rounded-xl border border-slate-200 hover:border-emerald-300 bg-slate-50/50 transition cursor-pointer flex items-center justify-between gap-3"
                >
                  <div className="min-w-0">
                    <div className="font-bold text-xs text-slate-800 truncate">
                      {bk.serviceTitle || bk.category || 'Home Service'}
                    </div>
                    <p className="text-[11px] text-slate-500 truncate mt-0.5">
                      {bk.customerName} → {bk.providerName || bk.caregiverName || 'Provider'} • {bk.scheduledDate}
                    </p>
                  </div>
                  <div className="text-right shrink-0">
                    <div className="text-xs font-black text-[#1B4D3E]">
                      LKR {Number(bk.amount || 0).toLocaleString()}
                    </div>
                    <span
                      className={`inline-block mt-0.5 text-[10px] px-2 py-0.5 rounded-full font-bold border ${statusPillClass(
                        bk.bookingStatus || bk.status
                      )}`}
                    >
                      {bk.bookingStatus || bk.status || 'Requested'}
                    </span>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <div className="p-6 text-center rounded-xl bg-slate-50 border border-slate-100 text-xs text-slate-400">
              No bookings recorded yet.
            </div>
          )}
        </div>

        {/* Queue 4: Recent Customer Posts */}
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-2">
              <div className="p-1.5 rounded-lg bg-teal-50 text-teal-700">
                <FileText className="w-4 h-4" />
              </div>
              <h3 className="text-sm font-bold text-[#1A3C5E]">
                Recent Customer Posts ({customerPosts.length})
              </h3>
            </div>
            <button
              onClick={() => setActiveTab('posts')}
              className="text-xs font-bold text-emerald-700 hover:text-emerald-800 flex items-center gap-0.5"
            >
              <span>View All</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </button>
          </div>

          {customerPosts.length > 0 ? (
            <div className="space-y-2.5">
              {customerPosts.slice(0, 3).map((post) => (
                <div
                  key={post.id}
                  onClick={() => onInspectPost(post)}
                  className="p-3 rounded-xl border border-slate-200 hover:border-teal-300 bg-slate-50/50 transition cursor-pointer flex items-center justify-between gap-3"
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-1.5">
                      <span className="text-[10px] px-1.5 py-0.5 rounded font-bold bg-[#E8F8F8] text-[#00838F] shrink-0">
                        {post.category}
                      </span>
                      <span className="text-xs font-bold text-slate-800 truncate">{post.title}</span>
                    </div>
                    <p className="text-[11px] text-slate-500 truncate mt-0.5">
                      {post.customerName} • {post.location} • {post.preferredDate}
                    </p>
                  </div>
                  <div className="text-right shrink-0">
                    <span className="text-xs font-black text-[#1A3C5E]">
                      {post.customerBudget > 0 ? `LKR ${post.customerBudget.toLocaleString()}` : 'Open'}
                    </span>
                    <span className="text-[10px] font-bold text-teal-700 block">
                      {post.bids?.length || post.quotationsCount || 0} Quotes
                    </span>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <div className="p-6 text-center rounded-xl bg-slate-50 border border-slate-100 text-xs text-slate-400">
              No active customer posts right now.
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
