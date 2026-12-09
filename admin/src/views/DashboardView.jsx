import React from 'react';
import {
  Users,
  ShieldCheck,
  FileText,
  Wallet,
  AlertTriangle,
  ArrowUpRight,
  CheckCircle2,
  Clock,
  Sparkles,
  ChevronRight,
  Eye,
  Check,
  X,
  CreditCard,
  Building,
  TrendingUp,
  ShieldAlert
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
  PieChart,
  Pie,
  Cell
} from 'recharts';

export default function DashboardView({
  stats,
  topUpRequests,
  customerPosts,
  providers,
  sosAlerts,
  monthlyFinancialData,
  categoryData,
  onReviewTopUp,
  onInspectProvider,
  onInspectPost,
  setActiveTab,
}) {
  const pendingTopups = topUpRequests.filter((r) => r.status === 'Pending');
  const pendingTopupSum = pendingTopups.reduce((acc, r) => acc + (Number(r.amount) || 0), 0);
  const pendingProviders = providers.filter((p) => p.verificationStatus === 'Pending Verification');
  const activeSos = sosAlerts.filter((s) => s.status === 'Active Emergency');
  const leadingCategories = categoryData.slice(0, 2).map((c) => c.name).filter(Boolean).join(' & ');

  const COLORS = ['#2BAAAA', '#00838F', '#E53935', '#38B27E', '#6C63FF', '#FF2B66', '#E09000'];

  return (
    <div className="p-8 space-y-8 max-w-7xl mx-auto">
      {/* Critical Active SOS Emergency Alert Marquee Banner */}
      {activeSos.length > 0 && (
        <div className="p-4 rounded-2xl bg-gradient-to-r from-red-600 via-rose-600 to-red-700 text-white shadow-xl shadow-red-200 flex flex-col md:flex-row items-start md:items-center justify-between gap-4 border border-red-500 animate-pulse">
          <div className="flex items-center space-x-3.5">
            <div className="p-2.5 bg-white/20 rounded-xl">
              <ShieldAlert className="w-6 h-6 animate-bounce" />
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
                SOS Activated: {activeSos[0].customerName || activeSos[0].triggeredBy || 'Customer'} in {activeSos[0].locationAddress || activeSos[0].location || 'Colombo'}
              </h3>
              <p className="text-xs text-red-100">
                Service: {activeSos[0].serviceTitle || 'Active Service'} • Provider: {activeSos[0].providerName || 'Assigned Provider'}
              </p>
            </div>
          </div>
          <button
            onClick={() => setActiveTab('sos')}
            className="px-5 py-2.5 bg-white text-red-700 hover:bg-red-50 font-bold rounded-xl text-xs shadow-lg transition flex items-center space-x-1.5 shrink-0"
          >
            <span>Open SOS Incident Console</span>
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>
      )}

      {/* Top 4 Primary KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
        {/* Card 1: Total Platform Revenue */}
        <div
          onClick={() => setActiveTab('bookings')}
          className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition cursor-pointer"
        >
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Bookings &amp; Revenue</span>
            <div className="p-2 rounded-xl bg-emerald-50 text-emerald-700 border border-emerald-200">
              <ShieldCheck className="w-4.5 h-4.5" />
            </div>
          </div>
          <div className="text-2xl font-black text-[#1B4D3E]">
            LKR {(stats.monthlyRevenue || stats.totalRevenue || 0).toLocaleString()}
          </div>
          <div className="flex items-center justify-between mt-2 text-xs">
            <span className="text-emerald-600 font-semibold flex items-center gap-0.5">
              <TrendingUp className="w-3.5 h-3.5" />
              {stats.totalBookings || 0} Bookings
            </span>
            <span className="text-slate-400">View All →</span>
          </div>
        </div>

        {/* Card 2: Pending Top-Up Approvals */}
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition">
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Pending Top-Ups</span>
            <div className="p-2 rounded-xl bg-amber-50 text-amber-700 border border-amber-200">
              <Wallet className="w-4.5 h-4.5" />
            </div>
          </div>
          <div className="flex items-baseline space-x-2">
            <span className="text-2xl font-black text-amber-600">{pendingTopups.length}</span>
            <span className="text-xs font-semibold text-slate-500">
              (LKR {pendingTopupSum.toLocaleString()})
            </span>
          </div>
          <div className="flex items-center justify-between mt-2 text-xs">
            <button
              onClick={() => setActiveTab('topups')}
              className="text-amber-700 hover:text-amber-800 font-bold flex items-center gap-1 cursor-pointer"
            >
              <span>Review Requests</span>
              <ArrowUpRight className="w-3.5 h-3.5" />
            </button>
            <span className="text-slate-400">Admin approval</span>
          </div>
        </div>

        {/* Card 3: Active Customer Service Posts */}
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition">
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Active Service Posts</span>
            <div className="p-2 rounded-xl bg-teal-50 text-teal-700 border border-teal-200">
              <FileText className="w-4.5 h-4.5" />
            </div>
          </div>
          <div className="text-2xl font-black text-[#1A3C5E]">
            {stats.activeServicePosts || 0}
          </div>
          <div className="flex items-center justify-between mt-2 text-xs">
            <span className="text-teal-700 font-medium">{stats.totalBidsPlaced || 0} provider proposals</span>
            <button
              onClick={() => setActiveTab('posts')}
              className="text-teal-700 hover:text-teal-800 font-bold flex items-center gap-1 cursor-pointer"
            >
              <span>Explore</span>
              <ArrowUpRight className="w-3.5 h-3.5" />
            </button>
          </div>
        </div>

        {/* Card 4: Verified Providers & Caregivers */}
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition">
          <div className="flex items-center justify-between mb-3">
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Verified Providers</span>
            <div className="p-2 rounded-xl bg-blue-50 text-blue-700 border border-blue-200">
              <Users className="w-4.5 h-4.5" />
            </div>
          </div>
          <div className="flex items-baseline space-x-2">
            <span className="text-2xl font-black text-[#1A3C5E]">{stats.verifiedProviders}</span>
            {pendingProviders.length > 0 && (
              <span className="text-xs font-bold px-1.5 py-0.5 rounded bg-emerald-100 text-emerald-800">
                +{pendingProviders.length} Pending
              </span>
            )}
          </div>
          <div className="flex items-center justify-between mt-2 text-xs">
            <span className="text-slate-400">Total customers: {stats.totalCustomers}</span>
            <button
              onClick={() => setActiveTab('providers')}
              className="text-blue-700 hover:text-blue-800 font-bold flex items-center gap-1"
            >
              <span>Manage</span>
              <ArrowUpRight className="w-3.5 h-3.5" />
            </button>
          </div>
        </div>
      </div>

      {/* Graph Charts Section */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Chart 1: Booking Volume & Platform Revenue (Recharts Area Chart) */}
        <div className="lg:col-span-2 p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 mb-6">
            <div>
              <h3 className="text-base font-bold text-[#1A3C5E]">Booking Volume &amp; Platform Revenue</h3>
              <p className="text-xs text-slate-400">Monthly booking volume vs platform commission (LKR)</p>
            </div>
            <div className="flex items-center space-x-3 text-xs">
              <span className="flex items-center gap-1 text-[#2D6A4F] font-semibold">
                <span className="w-3 h-3 rounded-sm bg-[#2D6A4F]"></span> Booking Volume
              </span>
              <span className="flex items-center gap-1 text-teal-600 font-semibold">
                <span className="w-3 h-3 rounded-sm bg-[#2BAAAA]"></span> Net Revenue
              </span>
            </div>
          </div>

          <div className="h-72 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={monthlyFinancialData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                <defs>
                  <linearGradient id="colorBookingVol" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#2D6A4F" stopOpacity={0.4} />
                    <stop offset="95%" stopColor="#2D6A4F" stopOpacity={0.0} />
                  </linearGradient>
                  <linearGradient id="colorRevenue" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#2BAAAA" stopOpacity={0.4} />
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

        {/* Chart 2: Service Category Distribution (Recharts Bar Chart) */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex flex-col justify-between">
          <div>
            <div className="flex items-center justify-between mb-4">
              <div>
                <h3 className="text-base font-bold text-[#1A3C5E]">Top Service Categories</h3>
                <p className="text-xs text-slate-400">Total jobs completed by trade & care</p>
              </div>
              <span className="text-xs font-bold text-emerald-700 bg-emerald-50 px-2 py-0.5 rounded border border-emerald-200">
                {categoryData.length} Active
              </span>
            </div>

            <div className="h-64 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={categoryData} layout="vertical" margin={{ top: 5, right: 10, left: 15, bottom: 5 }}>
                  <CartesianGrid strokeDasharray="3 3" horizontal={false} stroke="#f1f5f9" />
                  <XAxis type="number" tick={{ fontSize: 10, fill: '#64748b' }} axisLine={false} tickLine={false} />
                  <YAxis
                    dataKey="name"
                    type="category"
                    tick={{ fontSize: 10, fill: '#1A3C5E', fontWeight: 500 }}
                    axisLine={false}
                    tickLine={false}
                    width={90}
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
                  <Bar dataKey="jobs" fill="#2D6A4F" radius={[0, 6, 6, 0]}>
                    {categoryData.map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.color || COLORS[index % COLORS.length]} />
                    ))}
                  </Bar>
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>

          <div className="pt-3 border-t border-slate-100 flex items-center justify-between text-xs text-slate-500">
            <span>Leading: {leadingCategories || 'Loading...'}</span>
            <button onClick={() => setActiveTab('analytics')} className="text-emerald-700 font-bold hover:underline cursor-pointer">
              Detailed Reports →
            </button>
          </div>
        </div>
      </div>

      {/* Action Tables Grid: Wallet Top-Up Queue + Recent Customer Posts */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Module 1: Provider Top-Up Approvals Queue */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center space-x-2">
              <div className="p-1.5 rounded-lg bg-amber-50 text-amber-700">
                <Wallet className="w-4 h-4" />
              </div>
              <h3 className="text-base font-bold text-[#1A3C5E]">Pending Top-Ups</h3>
            </div>
            <button
              onClick={() => setActiveTab('topups')}
              className="text-xs font-bold text-emerald-700 hover:text-emerald-800 flex items-center gap-1"
            >
              <span>View All ({topUpRequests.length})</span>
              <ChevronRight className="w-4 h-4" />
            </button>
          </div>

          {pendingTopups.length > 0 ? (
            <div className="space-y-3">
              {pendingTopups.slice(0, 3).map((req) => (
                <div
                  key={req.id}
                  className="p-3.5 rounded-xl border border-slate-200 hover:border-amber-300 bg-slate-50/50 hover:bg-amber-50/20 transition flex items-center justify-between gap-3"
                >
                  <div className="flex items-center space-x-3 min-w-0">
                    <img
                      src={req.avatar || `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(req.providerName || 'P')}`}
                      alt={req.providerName}
                      onError={(e) => {
                        e.currentTarget.onerror = null;
                        e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(req.providerName || 'P')}`;
                      }}
                      className="w-10 h-10 rounded-full object-cover ring-2 ring-amber-300/40 shrink-0"
                    />
                    <div className="truncate">
                      <div className="flex items-center space-x-1.5">
                        <span className="font-bold text-xs text-slate-800 truncate">{req.providerName}</span>
                        <span className="text-[10px] px-1.5 py-0.2 rounded bg-slate-200 text-slate-700 font-medium">
                          {req.category}
                        </span>
                      </div>
                      <p className="text-[11px] text-slate-500 truncate">
                        {req.paymentMethod || req.bankName || 'Wallet Top-Up'} • <span className="font-mono">{req.referenceNumber}</span>
                      </p>
                    </div>
                  </div>

                  <div className="flex items-center space-x-3 shrink-0">
                    <div className="text-right">
                      <span className="text-xs font-black text-[#1B4D3E]">
                        LKR {(req.amount || 0).toLocaleString()}
                      </span>
                      <span className="text-[10px] text-amber-700 font-medium block">Pending Approval</span>
                    </div>

                    <button
                      onClick={() => onReviewTopUp(req)}
                      className="px-3 py-1.5 rounded-lg bg-emerald-700 hover:bg-emerald-800 text-white text-xs font-bold shadow-xs transition"
                    >
                      Audit
                    </button>
                  </div>
                </div>
              ))}
            </div>
          ) : (
            <div className="p-8 text-center rounded-xl bg-slate-50 border border-slate-100 text-xs text-slate-400">
              No pending top-up requests at the moment. All provider wallets are updated!
            </div>
          )}
        </div>

        {/* Module 2: Recent Customer Service Posts (Reverse Bidding) */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center space-x-2">
              <div className="p-1.5 rounded-lg bg-teal-50 text-teal-700">
                <FileText className="w-4 h-4" />
              </div>
              <h3 className="text-base font-bold text-[#1A3C5E]">Recent Customer Posts</h3>
            </div>
            <button
              onClick={() => setActiveTab('posts')}
              className="text-xs font-bold text-emerald-700 hover:text-emerald-800 flex items-center gap-1"
            >
              <span>View All ({customerPosts.length})</span>
              <ChevronRight className="w-4 h-4" />
            </button>
          </div>

          <div className="space-y-3">
            {customerPosts.slice(0, 3).map((post) => (
              <div
                key={post.id}
                onClick={() => onInspectPost(post)}
                className="p-3.5 rounded-xl border border-slate-200 hover:border-teal-300 bg-slate-50/50 hover:bg-teal-50/20 transition cursor-pointer flex items-center justify-between gap-3"
              >
                <div className="min-w-0">
                  <div className="flex items-center space-x-1.5 mb-1">
                    <span className="text-[10px] px-1.5 py-0.5 rounded font-bold bg-[#E8F8F8] text-[#00838F]">
                      {post.category}
                    </span>
                    <span className="text-xs font-bold text-slate-800 truncate">{post.title}</span>
                  </div>
                  <p className="text-[11px] text-slate-500 truncate">
                    {post.customerName} • {post.location} • Prefers: {post.preferredDate}
                  </p>
                </div>

                <div className="text-right shrink-0">
                  <span className="text-xs font-black text-[#1A3C5E]">
                    {post.customerBudget > 0 ? `LKR ${post.customerBudget.toLocaleString()}` : 'Open'}
                  </span>
                  <span className="text-[10px] font-bold text-teal-700 block">
                    {post.bids?.length || post.quotationsCount || 0} Proposals
                  </span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}

