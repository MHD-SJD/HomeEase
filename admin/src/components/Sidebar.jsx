import React from 'react';
import {
  LayoutDashboard,
  Wallet,
  ShieldCheck,
  FileText,
  Users,
  CalendarCheck,
  AlertTriangle,
  Award,
  MessageSquareWarning,
  BarChart3,
  Settings,
  ChevronRight,
  Shield,
  LogOut,
  Sparkles
} from 'lucide-react';

export default function Sidebar({
  activeTab,
  setActiveTab,
  pendingTopupsCount,
  activeSosCount,
  pendingVerificationsCount,
}) {
  const menuItems = [
    { id: 'dashboard', label: 'Dashboard', icon: LayoutDashboard },
    {
      id: 'topups',
      label: 'Wallet Top-ups',
      icon: Wallet,
      badge: pendingTopupsCount > 0 ? pendingTopupsCount : null,
      badgeColor: 'bg-amber-400/25 text-amber-200 border border-amber-300/50 shadow-[0_0_15px_rgba(245,158,11,0.3),inset_0_1px_1px_rgba(255,255,255,0.6)]',
    },
    {
      id: 'providers',
      label: 'Service Providers',
      icon: ShieldCheck,
      badge: pendingVerificationsCount > 0 ? pendingVerificationsCount : null,
      badgeColor: 'bg-emerald-400/25 text-emerald-200 border border-emerald-300/50 shadow-[0_0_15px_rgba(16,185,129,0.3),inset_0_1px_1px_rgba(255,255,255,0.6)]',
    },
    { id: 'posts', label: 'Customer Posts', icon: FileText },
    { id: 'customers', label: 'Customers', icon: Users },
    { id: 'bookings', label: 'Bookings & Escrow', icon: CalendarCheck },
    {
      id: 'sos',
      label: 'SOS Emergency',
      icon: AlertTriangle,
      badge: activeSosCount > 0 ? `${activeSosCount} ACTIVE` : null,
      badgeColor: 'bg-rose-500/30 text-rose-200 border border-rose-400/70 shadow-[0_0_20px_rgba(244,63,94,0.6),inset_0_1px_1px_rgba(255,255,255,0.8)] animate-pulse',
    },
    { id: 'warranties', label: 'Digital Warranties', icon: Award },
    { id: 'complaints', label: 'Disputes & Complaints', icon: MessageSquareWarning },
    { id: 'analytics', label: 'Analytics & Reports', icon: BarChart3 },
    { id: 'settings', label: 'Platform Settings', icon: Settings },
  ];

  return (
    <aside className="w-68 relative bg-gradient-to-b from-[#0e2c21]/80 via-[#0a2219]/75 to-[#061711]/90 backdrop-blur-3xl text-white flex flex-col shrink-0 h-screen sticky top-0 shadow-[0_20px_50px_rgba(0,0,0,0.5)] border-r border-white/20 select-none overflow-hidden">
      {/* ── Liquid Fluid Blobs in Motion (Floating Under Glass) ── */}
      <div className="absolute -top-12 -left-12 w-64 h-64 bg-gradient-to-br from-teal-400/35 via-emerald-500/25 to-transparent rounded-full blur-3xl pointer-events-none animate-blob-1"></div>
      <div className="absolute top-1/3 -right-16 w-60 h-60 bg-gradient-to-bl from-emerald-400/30 via-cyan-400/20 to-transparent rounded-full blur-3xl pointer-events-none animate-blob-2"></div>
      <div className="absolute -bottom-16 -left-10 w-72 h-72 bg-gradient-to-tr from-[#1B4D3E]/40 via-teal-500/25 to-emerald-300/15 rounded-full blur-3xl pointer-events-none animate-blob-3"></div>

      {/* ── Liquid Glass Specular Shimmer Layer ── */}
      <div className="absolute inset-0 bg-gradient-to-b from-white/[0.08] via-transparent to-white/[0.02] pointer-events-none"></div>

      {/* ── 1. Liquid Glass Header ── */}
      <div className="p-5 border-b border-white/15 bg-white/[0.03] backdrop-blur-2xl flex items-center space-x-3.5 relative z-10 shadow-[inset_0_1px_1px_rgba(255,255,255,0.2)]">
        {/* Liquid Pebble Logo Container */}
        <div className="relative group cursor-pointer">
          <div className="w-11 h-11 rounded-2xl bg-gradient-to-br from-white/30 via-emerald-400/25 to-teal-400/15 backdrop-blur-2xl border border-white/40 flex items-center justify-center shadow-[0_8px_32px_0_rgba(0,0,0,0.37),inset_0_2px_4px_rgba(255,255,255,0.7)] group-hover:scale-105 transition-all duration-300">
            <Shield className="w-5 h-5 stroke-[2.4] text-emerald-200 drop-shadow-[0_2px_8px_rgba(0,255,180,0.5)]" />
          </div>
        </div>

        <div>
          <div className="flex items-center space-x-1.5">
            <h1 className="text-xl font-black tracking-tight text-white drop-shadow-[0_2px_10px_rgba(255,255,255,0.2)]">
              HomeEase
            </h1>
            <span className="text-[9px] uppercase font-black tracking-wider px-2 py-0.5 rounded-full bg-gradient-to-r from-emerald-400/20 to-teal-400/20 text-emerald-200 border border-white/30 backdrop-blur-md shadow-[inset_0_1px_1px_rgba(255,255,255,0.4)]">
              Admin
            </span>
          </div>
          <p className="text-[11px] text-emerald-200/80 font-medium tracking-wide drop-shadow-xs">
            Smart Platform Control
          </p>
        </div>
      </div>

      {/* ── 2. Liquid Navigation Menu ── */}
      <div className="flex-1 overflow-y-auto px-3.5 py-4 space-y-1 relative z-10 custom-scroll">
        <div className="px-3 pb-2 text-[10px] font-extrabold text-emerald-300/70 uppercase tracking-widest flex items-center justify-between">
          <span>Management & Monitoring</span>
          <span className="w-6 h-px bg-white/20"></span>
        </div>

        {menuItems.map((item) => {
          const Icon = item.icon;
          const isActive = activeTab === item.id;

          return (
            <button
              key={item.id}
              onClick={() => setActiveTab(item.id)}
              className={`w-full flex items-center justify-between px-3.5 py-2.5 rounded-2xl text-xs font-semibold transition-all duration-300 group relative overflow-hidden ${
                isActive
                  ? 'bg-gradient-to-r from-white/25 via-emerald-400/20 to-teal-400/25 backdrop-blur-2xl text-white shadow-[0_8px_32px_0_rgba(16,185,129,0.25),inset_0_1px_2px_rgba(255,255,255,0.6),inset_0_-1px_1px_rgba(0,0,0,0.3)] border border-white/35 translate-x-1'
                  : 'text-emerald-100/75 hover:bg-white/[0.09] hover:border-white/20 hover:text-white hover:translate-x-1 border border-transparent backdrop-blur-xs'
              }`}
            >
              {/* Gloss Reflection Highlights on Active Liquid Capsule */}
              {isActive && (
                <>
                  <div className="absolute top-0 left-0 right-0 h-1/2 bg-gradient-to-b from-white/30 to-transparent rounded-t-2xl pointer-events-none"></div>
                  <div className="absolute left-1 top-1/2 -translate-y-1/2 w-1 h-5 bg-gradient-to-b from-teal-200 to-emerald-400 rounded-full shadow-[0_0_10px_#2dd4bf]"></div>
                </>
              )}

              <div className="flex items-center space-x-3 relative z-10">
                <Icon
                  className={`w-4.5 h-4.5 transition-all duration-200 ${
                    isActive
                      ? 'text-teal-200 drop-shadow-[0_0_8px_rgba(45,212,191,0.6)] scale-110'
                      : 'text-emerald-300/70 group-hover:text-emerald-100 group-hover:scale-105'
                  }`}
                />
                <span className="truncate tracking-wide drop-shadow-xs">{item.label}</span>
              </div>

              <div className="flex items-center space-x-1.5 relative z-10">
                {item.badge && (
                  <span
                    className={`text-[9px] font-black px-2 py-0.5 rounded-full backdrop-blur-xl transition-transform duration-200 ${item.badgeColor}`}
                  >
                    {item.badge}
                  </span>
                )}
                {isActive && (
                  <ChevronRight className="w-4 h-4 text-teal-200 drop-shadow-[0_0_6px_rgba(45,212,191,0.8)] animate-pulse" />
                )}
              </div>
            </button>
          );
        })}
      </div>

      {/* ── 3. Sri Lanka Node Liquid Glass Card ── */}
      <div className="p-3 mx-3.5 mb-3 rounded-2xl bg-gradient-to-br from-white/10 via-white/[0.04] to-emerald-950/30 backdrop-blur-2xl border border-white/20 shadow-[0_8px_32px_0_rgba(0,0,0,0.3),inset_0_1px_2px_rgba(255,255,255,0.3)] text-xs relative z-10 overflow-hidden">
        {/* Gloss Top Specular Line */}
        <div className="absolute top-0 left-0 right-0 h-px bg-gradient-to-r from-transparent via-white/40 to-transparent"></div>

        <div className="flex items-center justify-between text-emerald-200 font-semibold mb-1.5">
          <span className="flex items-center gap-1.5 text-[11px] drop-shadow-xs">
            <span className="relative flex h-2 w-2">
              <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
              <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-400 shadow-[0_0_8px_#34d399]"></span>
            </span>
            <span>Sri Lanka Node</span>
          </span>
          <span className="text-[10px] text-emerald-300 font-mono font-bold bg-white/10 px-2 py-0.5 rounded-full border border-white/20 shadow-[inset_0_1px_1px_rgba(255,255,255,0.4)]">
            Kurunegala HQ
          </span>
        </div>

        <div className="flex items-center justify-between text-[11px] text-emerald-200/80 mt-1">
          <span>Escrow Custody</span>
          <span className="text-teal-300 font-bold drop-shadow-[0_0_6px_rgba(45,212,191,0.5)]">
            100% Protected
          </span>
        </div>

        {/* Liquid Indicator Bar */}
        <div className="w-full bg-black/40 rounded-full h-1.5 mt-2 overflow-hidden border border-white/10 shadow-inner">
          <div className="bg-gradient-to-r from-teal-400 via-emerald-400 to-cyan-300 h-1.5 rounded-full w-full shadow-[0_0_10px_#2dd4bf]"></div>
        </div>
      </div>

      {/* ── 4. Admin User Profile (Liquid Glass Footer) ── */}
      <div className="p-3.5 border-t border-white/15 bg-white/[0.04] backdrop-blur-2xl flex items-center justify-between relative z-10 shadow-[inset_0_1px_1px_rgba(255,255,255,0.2)]">
        <div className="flex items-center space-x-3">
          <div className="relative">
            <div className="w-9 h-9 rounded-full ring-2 ring-white/40 bg-gradient-to-tr from-emerald-400 via-teal-400 to-[#1B4D3E] flex items-center justify-center text-white font-black text-xs shadow-[0_0_15px_rgba(45,212,191,0.5),inset_0_1px_2px_rgba(255,255,255,0.7)]">
              PB
            </div>
            <span className="absolute bottom-0 right-0 w-2.5 h-2.5 rounded-full bg-emerald-400 border-2 border-[#091711] shadow-[0_0_6px_#34d399]"></span>
          </div>

          <div className="text-left overflow-hidden">
            <p className="text-xs font-bold text-white truncate flex items-center gap-1 drop-shadow-xs">
              Pasan Bandara
              <Sparkles className="w-3 h-3 text-amber-300 drop-shadow-[0_0_6px_rgba(251,191,36,0.6)]" />
            </p>
            <p className="text-[10px] text-emerald-300/80 truncate font-mono">
              Super Administrator
            </p>
          </div>
        </div>

        <button
          title="Sign out"
          onClick={() => alert('Logged in as Super Admin. Session is secured.')}
          className="p-2 rounded-xl text-emerald-200/80 hover:text-white hover:bg-white/15 border border-transparent hover:border-white/20 backdrop-blur-md transition-all duration-200 shadow-sm hover:shadow-[0_0_12px_rgba(255,255,255,0.2)] cursor-pointer"
        >
          <LogOut className="w-4 h-4" />
        </button>
      </div>
    </aside>
  );
}
