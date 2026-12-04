import React from 'react';
import {
  BarChart3,
  TrendingUp,
  DollarSign,
  PieChart as PieIcon,
  MapPin,
  Calendar,
  Download,
  Share2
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
  Cell,
  Legend
} from 'recharts';

export default function AnalyticsView({
  stats,
  topUpRequests = [],
  monthlyFinancialData = [],
  categoryData = [],
  topDistricts = [],
}) {
  const COLORS = ['#1B4D3E', '#2D6A4F', '#2BAAAA', '#00838F', '#E53935', '#E09000', '#6C63FF'];
  const totalEscrowThroughput = monthlyFinancialData.reduce(
    (sum, item) => sum + Number(item.escrowVolume || 0),
    0
  ) || Number(stats?.escrowBalance || 0);
  const totalCommission = monthlyFinancialData.reduce(
    (sum, item) => sum + Number(item.revenue || 0),
    0
  ) || Number(stats?.monthlyRevenue || 0);
  const totalTopupsHandled = topUpRequests.reduce(
    (sum, item) => sum + Number(item.amount || 0),
    0
  );

  return (
    <div className="p-8 space-y-8 max-w-7xl mx-auto">
      {/* Header and Export */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h2 className="text-xl font-bold text-[#1A3C5E]">Analytics & Financial Graph Reports</h2>
          <p className="text-xs text-slate-500">Comprehensive multi-dimensional performance intelligence for HomeEase</p>
        </div>
        <button
          onClick={() => alert('Exporting complete audit report as CSV...')}
          className="px-4 py-2 bg-white border border-slate-200 hover:bg-slate-50 text-slate-700 font-bold rounded-xl text-xs shadow-xs flex items-center gap-1.5 transition self-start sm:self-auto cursor-pointer"
        >
          <Download className="w-4 h-4 text-[#2D6A4F]" />
          <span>Export Analytics CSV</span>
        </button>
      </div>

      {/* Top 3 High Level Summary Cards (Live PostgreSQL Totals) */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-5">
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Total Booking & Escrow Throughput</span>
          <div className="text-2xl font-black text-[#1B4D3E] mt-1">LKR {totalEscrowThroughput.toLocaleString()}</div>
          <span className="text-xs text-emerald-600 font-medium mt-1 flex items-center gap-1">
            <TrendingUp className="w-3.5 h-3.5" /> Live Database Volume
          </span>
        </div>

        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Platform Commission Earned</span>
          <div className="text-2xl font-black text-teal-700 mt-1">LKR {totalCommission.toLocaleString()}</div>
          <span className="text-xs text-slate-400 mt-1 block">Net revenue retained from DB</span>
        </div>

        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Total Wallet Top-ups Handled</span>
          <div className="text-2xl font-black text-amber-600 mt-1">LKR {totalTopupsHandled.toLocaleString()}</div>
          <span className="text-xs text-slate-400 mt-1 block">{topUpRequests.length} top-up records in DB</span>
        </div>
      </div>

      {/* Chart 1: Financial Growth Flow (Area Chart) */}
      <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
          <div>
            <h3 className="text-base font-bold text-[#1A3C5E]">Escrow Volume vs Platform Revenue Growth</h3>
            <p className="text-xs text-slate-400">Monthly breakdown of gross customer escrow deposits and net platform earnings</p>
          </div>
          <div className="flex items-center space-x-3 text-xs">
            <span className="flex items-center gap-1 text-[#2D6A4F] font-semibold">
              <span className="w-3 h-3 rounded-sm bg-[#2D6A4F]"></span> Escrow Volume
            </span>
            <span className="flex items-center gap-1 text-teal-600 font-semibold">
              <span className="w-3 h-3 rounded-sm bg-[#2BAAAA]"></span> Net Commission
            </span>
          </div>
        </div>

        <div className="h-80 w-full">
          <ResponsiveContainer width="100%" height="100%">
            <AreaChart data={monthlyFinancialData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
              <defs>
                <linearGradient id="analyticsEscrow" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="5%" stopColor="#2D6A4F" stopOpacity={0.4} />
                  <stop offset="95%" stopColor="#2D6A4F" stopOpacity={0.0} />
                </linearGradient>
                <linearGradient id="analyticsRevenue" x1="0" y1="0" x2="0" y2="1">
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
                formatter={(val, name) => [
                  `LKR ${Number(val).toLocaleString()}`,
                  name === 'escrowVolume' ? 'Escrow Volume' : 'Net Revenue',
                ]}
                contentStyle={{
                  backgroundColor: '#ffffff',
                  borderRadius: '12px',
                  boxShadow: '0 10px 15px -3px rgba(0,0,0,0.1)',
                  border: '1px solid #e2e8f0',
                  fontSize: '12px',
                }}
              />
              <Area type="monotone" dataKey="escrowVolume" stroke="#2D6A4F" strokeWidth={3} fill="url(#analyticsEscrow)" />
              <Area type="monotone" dataKey="revenue" stroke="#2BAAAA" strokeWidth={2.5} fill="url(#analyticsRevenue)" />
            </AreaChart>
          </ResponsiveContainer>
        </div>
      </div>

      {/* Grid: Wallet Top-Up Volume Trends & Category Revenue */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Chart 2: Monthly Provider Wallet Top-Up Volume */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs space-y-4">
          <div>
            <h3 className="text-base font-bold text-[#1A3C5E]">Provider Wallet Top-Up Pipeline</h3>
            <p className="text-xs text-slate-400">Monthly bank transfer deposits approved by admin (LKR)</p>
          </div>

          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={monthlyFinancialData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f1f5f9" />
                <XAxis dataKey="month" tick={{ fontSize: 10, fill: '#64748b' }} axisLine={false} tickLine={false} />
                <YAxis
                  tick={{ fontSize: 10, fill: '#64748b' }}
                  axisLine={false}
                  tickLine={false}
                  tickFormatter={(val) => `LKR ${(val / 1000).toFixed(0)}k`}
                />
                <Tooltip
                  formatter={(val) => [`LKR ${Number(val).toLocaleString()}`, 'Top-Up Total']}
                  contentStyle={{
                    backgroundColor: '#ffffff',
                    borderRadius: '10px',
                    border: '1px solid #e2e8f0',
                    fontSize: '11px',
                  }}
                />
                <Bar dataKey="topupVolume" fill="#E09000" radius={[6, 6, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>

        {/* Chart 3: Category Revenue Distribution */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs space-y-4">
          <div>
            <h3 className="text-base font-bold text-[#1A3C5E]">Gross Value by Service Category</h3>
            <p className="text-xs text-slate-400">Total economic volume generated per sector (LKR)</p>
          </div>

          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={categoryData} margin={{ top: 10, right: 10, left: 0, bottom: 0 }}>
                <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#f1f5f9" />
                <XAxis dataKey="name" tick={{ fontSize: 10, fill: '#64748b' }} axisLine={false} tickLine={false} />
                <YAxis
                  tick={{ fontSize: 10, fill: '#64748b' }}
                  axisLine={false}
                  tickLine={false}
                  tickFormatter={(val) => `LKR ${(val / 1000).toFixed(0)}k`}
                />
                <Tooltip
                  formatter={(val) => [`LKR ${Number(val).toLocaleString()}`, 'Category Volume']}
                  contentStyle={{
                    backgroundColor: '#ffffff',
                    borderRadius: '10px',
                    border: '1px solid #e2e8f0',
                    fontSize: '11px',
                  }}
                />
                <Bar dataKey="revenue" radius={[6, 6, 0, 0]}>
                  {categoryData.map((entry, index) => (
                    <Cell key={`cell-${index}`} fill={COLORS[index % COLORS.length]} />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      </div>

      {/* District / Regional Breakdown Table */}
      <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
        <h3 className="text-base font-bold text-[#1A3C5E] mb-1">Sri Lanka Geographic Reach</h3>
        <p className="text-xs text-slate-400 mb-4">Completed services distribution across key provinces</p>

        <div className="grid grid-cols-1 sm:grid-cols-4 gap-4">
          {topDistricts.map((dist, idx) => (
            <div key={idx} className="p-4 rounded-xl bg-slate-50 border border-slate-200">
              <span className="text-xs font-bold text-slate-700 flex items-center gap-1">
                <MapPin className="w-3.5 h-3.5 text-[#2D6A4F]" />
                {dist.district}
              </span>
              <div className="flex items-baseline space-x-2 mt-2">
                <span className="text-xl font-black text-[#1A3C5E]">{dist.jobs}</span>
                <span className="text-xs text-slate-400">jobs</span>
              </div>
              <div className="w-full bg-slate-200 rounded-full h-1.5 mt-2 overflow-hidden">
                <div
                  className="bg-[#2D6A4F] h-1.5 rounded-full"
                  style={{ width: dist.share }}
                ></div>
              </div>
              <span className="text-[10px] text-slate-400 mt-1 block text-right">{dist.share} market share</span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

