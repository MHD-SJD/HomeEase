import React, { useState, useEffect } from 'react';
import {
  Search,
  Bell,
  AlertTriangle,
  Clock,
  ShieldAlert,
  Wallet,
  Sparkles,
  ChevronDown,
  RefreshCw,
} from 'lucide-react';

export default function Header({
  activeTab,
  setActiveTab,
  searchTerm,
  setSearchTerm,
  activeSosCount,
  pendingTopupsCount,
  pendingVerificationsCount,
  onRefresh,
  isRefreshing,
}) {
  const [timeString, setTimeString] = useState('');

  useEffect(() => {
    const updateTime = () => {
      const now = new Date();
      setTimeString(
        now.toLocaleTimeString('en-US', {
          timeZone: 'Asia/Colombo',
          hour: '2-digit',
          minute: '2-digit',
          second: '2-digit',
          hour12: true,
        })
      );
    };
    updateTime();
    const interval = setInterval(updateTime, 1000);
    return () => clearInterval(interval);
  }, []);

  const tabTitles = {
    dashboard: { title: 'Executive Overview', desc: 'HomeEase ecosystem KPIs, financial flow, and operational analytics' },
    topups: { title: 'Provider Wallet Top-up Approvals', desc: 'Review deposit slips, verify bank transactions, and approve wallet balance credits' },
    providers: { title: 'Service Providers & Caregivers', desc: 'Verify national IDs, police clearances, certifications, and manage account statuses' },
    posts: { title: 'Customer Service Posts', desc: 'Reverse marketplace quotation requests, provider bids, and demand moderation' },
    customers: { title: 'Customer Management', desc: 'Verified households, emergency contact lists, and booking histories' },
    bookings: { title: 'Bookings & Escrow Protection', desc: 'Real-time booking lifecycle, escrow funds custody, and auto-reassignment' },
    sos: { title: 'In-App SOS Emergency Protection', desc: 'Real-time safety command center, GPS tracking, and emergency broadcast response' },
    warranties: { title: 'Digital Maintenance Passports', desc: 'Digital repair warranties, parts records, and cryptographic QR verification' },
    complaints: { title: 'Disputes & Customer Complaints', desc: 'Arbitration console for escrow hold settlement and quality dispute resolution' },
    analytics: { title: 'Analytics & Financial Graphs', desc: 'Platform commissions, escrow volume, service category heatmaps, and growth trends' },
    settings: { title: 'Platform Governance & Policies', desc: 'Service commission rates, escrow hold rules, and auto-reassignment thresholds' },
  };

  const currentTabInfo = tabTitles[activeTab] || { title: 'Admin Console', desc: 'HomeEase Administration' };

  return (
    <header className="bg-white/95 backdrop-blur-md border-b border-slate-200/80 px-8 py-4 sticky top-0 z-30 flex items-center justify-between shadow-xs">
      {/* Title & Subtitle */}
      <div>
        <h2 className="text-xl font-bold text-[#1A3C5E] tracking-tight flex items-center gap-2">
          {currentTabInfo.title}
        </h2>
        <p className="text-xs text-slate-500 font-medium">{currentTabInfo.desc}</p>
      </div>

      {/* Center Search Bar */}
      <div className="flex-1 max-w-md mx-8">
        <div className="relative">
          <Search className="w-4 h-4 text-slate-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            placeholder="Search by provider, customer, transaction ref, or post..."
            className="w-full pl-10 pr-4 py-2 bg-slate-100/80 border border-slate-200/90 rounded-xl text-xs text-slate-800 placeholder-slate-400 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F] focus:bg-white transition"
          />
          {searchTerm && (
            <button
              onClick={() => setSearchTerm('')}
              className="absolute right-3 top-1/2 -translate-y-1/2 text-xs text-slate-400 hover:text-slate-600"
            >
              Clear
            </button>
          )}
        </div>
      </div>

      {/* Right Controls */}
      <div className="flex items-center space-x-3">
        {/* Sri Lanka Live Clock */}
        <div className="hidden lg:flex items-center space-x-1.5 px-3 py-1.5 rounded-lg bg-slate-100 border border-slate-200 text-slate-600 text-xs font-mono">
          <Clock className="w-3.5 h-3.5 text-slate-500" />
          <span>{timeString} (SLST)</span>
        </div>

        {/* SOS Emergency Button (flashing if active) */}
        {activeSosCount > 0 ? (
          <button
            onClick={() => setActiveTab('sos')}
            className="flex items-center space-x-2 px-3 py-1.5 rounded-xl bg-red-600 hover:bg-red-700 text-white font-semibold text-xs shadow-md shadow-red-200 animate-pulse transition cursor-pointer"
          >
            <ShieldAlert className="w-4 h-4 animate-bounce" />
            <span>{activeSosCount} Active SOS Alert!</span>
          </button>
        ) : (
          <div className="hidden sm:flex items-center space-x-1.5 px-3 py-1.5 rounded-xl bg-emerald-50 text-emerald-800 border border-emerald-200 text-xs font-medium">
            <span className="w-2 h-2 rounded-full bg-emerald-500"></span>
            <span>SOS Safe Mode</span>
          </div>
        )}

        {/* Pending Top-ups Pill Shortcut */}
        {pendingTopupsCount > 0 && (
          <button
            onClick={() => setActiveTab('topups')}
            className="flex items-center space-x-1.5 px-3 py-1.5 rounded-xl bg-amber-50 hover:bg-amber-100 text-amber-800 border border-amber-300 text-xs font-medium transition cursor-pointer"
          >
            <Wallet className="w-3.5 h-3.5 text-amber-600" />
            <span>{pendingTopupsCount} Top-ups Pending</span>
          </button>
        )}

        {/* Live Refresh Button */}
        <button
          onClick={onRefresh}
          disabled={isRefreshing}
          className="flex items-center space-x-1.5 px-3 py-1.5 rounded-xl bg-slate-100 hover:bg-slate-200 border border-slate-300 text-slate-700 text-xs font-semibold transition cursor-pointer"
          title="Sync with Live Database"
        >
          <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin text-[#2D6A4F]' : 'text-slate-600'}`} />
          <span>{isRefreshing ? 'Syncing...' : 'Sync Live'}</span>
        </button>

        {/* Notification Bell */}
        <button
          onClick={() => {
            if (pendingTopupsCount > 0) setActiveTab('topups');
            else if (pendingVerificationsCount > 0) setActiveTab('providers');
          }}
          className="relative p-2 rounded-xl text-slate-500 hover:text-slate-800 hover:bg-slate-100 border border-slate-200 transition"
          title="Notifications"
        >
          <Bell className="w-4 h-4" />
          {pendingTopupsCount + pendingVerificationsCount + activeSosCount > 0 && (
            <span className="absolute -top-1 -right-1 w-4 h-4 bg-red-500 text-white rounded-full text-[9px] font-bold flex items-center justify-center">
              {pendingTopupsCount + pendingVerificationsCount + activeSosCount}
            </span>
          )}
        </button>
      </div>
    </header>
  );
}

