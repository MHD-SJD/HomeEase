import React, { useState } from 'react';
import {
  ShieldCheck,
  ShieldAlert,
  Users,
  Search,
  Filter,
  CheckCircle,
  XCircle,
  Star,
  MapPin,
  FileCheck,
  Phone,
  Briefcase,
  AlertTriangle,
  Eye,
  Wallet
} from 'lucide-react';

export default function ProvidersView({
  providers,
  onInspectProvider,
  onVerifyProvider,
  onRejectProvider,
  onSuspendProvider,
  onReactivateProvider,
  onEditProvider,
}) {
  const [activeFilter, setActiveFilter] = useState('all'); // 'all', 'pending', 'verified', 'suspended', 'caregivers', 'technicians'
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedCity, setSelectedCity] = useState('All');

  const filteredProviders = providers.filter((p) => {
    // Filter type
    if (activeFilter === 'pending' && p.verificationStatus !== 'Pending Verification') return false;
    if (activeFilter === 'verified' && p.verificationStatus !== 'Verified') return false;
    if (activeFilter === 'suspended' && p.verificationStatus !== 'Suspended') return false;
    if (activeFilter === 'caregivers' && p.type !== 'Caregiver') return false;
    if (activeFilter === 'technicians' && p.type !== 'Trade Specialist') return false;

    // City
    if (selectedCity !== 'All' && !p.city.toLowerCase().includes(selectedCity.toLowerCase())) return false;

    // Search query
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchName = p.name.toLowerCase().includes(q);
      const matchCat = p.category.toLowerCase().includes(q);
      const matchPhone = p.phone.includes(q);
      const matchNic = p.nic?.includes(q);
      if (!matchName && !matchCat && !matchPhone && !matchNic) return false;
    }
    return true;
  });

  const pendingCount = providers.filter((p) => p.verificationStatus === 'Pending Verification').length;
  const verifiedCount = providers.filter((p) => p.verificationStatus === 'Verified').length;
  const suspendedCount = providers.filter((p) => p.verificationStatus === 'Suspended').length;

  return (
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Top Header & Metrics */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Verified & Active</span>
            <span className="text-2xl font-black text-emerald-700 mt-1 block">{verifiedCount} Providers</span>
            <span className="text-xs text-slate-400">KYC & SLMC / Police cleared</span>
          </div>
          <div className="p-3 bg-emerald-50 text-emerald-600 rounded-2xl border border-emerald-200">
            <ShieldCheck className="w-6 h-6" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Pending Verifications</span>
            <span className="text-2xl font-black text-amber-600 mt-1 block">{pendingCount} Applications</span>
            <span className="text-xs text-slate-400">Needs certificate & NIC audit</span>
          </div>
          <div className="p-3 bg-amber-50 text-amber-600 rounded-2xl border border-amber-200">
            <FileCheck className="w-6 h-6" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Suspended / Flagged</span>
            <span className="text-2xl font-black text-rose-600 mt-1 block">{suspendedCount} Accounts</span>
            <span className="text-xs text-slate-400">Pending complaint dispute check</span>
          </div>
          <div className="p-3 bg-rose-50 text-rose-600 rounded-2xl border border-rose-200">
            <ShieldAlert className="w-6 h-6" />
          </div>
        </div>
      </div>

      {/* Filter Navigation Bar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-slate-200 pb-3">
        <div className="flex items-center space-x-2 overflow-x-auto">
          <button
            onClick={() => setActiveFilter('all')}
            className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition ${
              activeFilter === 'all' ? 'bg-[#2D6A4F] text-white shadow-xs' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            All Providers ({providers.length})
          </button>

          <button
            onClick={() => setActiveFilter('pending')}
            className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition flex items-center gap-1.5 ${
              activeFilter === 'pending' ? 'bg-[#2D6A4F] text-white shadow-xs' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            <span>Pending Review</span>
            {pendingCount > 0 && (
              <span className="px-1.5 py-0.2 rounded-full text-[10px] bg-amber-400 text-[#173D2F] font-black">
                {pendingCount}
              </span>
            )}
          </button>

          <button
            onClick={() => setActiveFilter('caregivers')}
            className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition ${
              activeFilter === 'caregivers' ? 'bg-[#2D6A4F] text-white shadow-xs' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            Caregivers (Nurses & Elderly)
          </button>

          <button
            onClick={() => setActiveFilter('technicians')}
            className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition ${
              activeFilter === 'technicians' ? 'bg-[#2D6A4F] text-white shadow-xs' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            Tradesmen (Plumbing, AC, Electrical)
          </button>

          <button
            onClick={() => setActiveFilter('suspended')}
            className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition ${
              activeFilter === 'suspended' ? 'bg-[#2D6A4F] text-white shadow-xs' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            Suspended ({suspendedCount})
          </button>
        </div>

        {/* City and Search */}
        <div className="flex items-center space-x-2">
          <select
            value={selectedCity}
            onChange={(e) => setSelectedCity(e.target.value)}
            className="px-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 focus:outline-none"
          >
            <option value="All">All Regions (SL)</option>
            <option value="Kurunegala">Kurunegala</option>
            <option value="Colombo">Colombo</option>
            <option value="Kandy">Kandy</option>
            <option value="Gampaha">Gampaha</option>
          </select>

          <div className="relative">
            <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search provider, NIC, phone..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
            />
          </div>
        </div>
      </div>

      {/* Providers Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
        {filteredProviders.map((provider) => (
          <div
            key={provider.id}
            className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition flex flex-col justify-between"
          >
            <div>
              {/* Card Header */}
              <div className="flex items-start justify-between gap-3 mb-4">
                <div className="flex items-center space-x-3">
                  <div className="relative">
                    <img
                      src={provider.avatar || `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(provider.name || 'P')}`}
                      alt={provider.name}
                      onError={(e) => {
                        e.currentTarget.onerror = null;
                        e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(provider.name || 'P')}`;
                      }}
                      className="w-12 h-12 rounded-full object-cover ring-2 ring-slate-100"
                    />
                    <span
                      className={`absolute bottom-0 right-0 w-3.5 h-3.5 rounded-full border-2 border-white ${
                        provider.isOnline ? 'bg-emerald-500' : 'bg-slate-300'
                      }`}
                      title={provider.isOnline ? 'Online' : 'Offline'}
                    />
                  </div>
                  <div>
                    <h4 className="font-bold text-slate-800 text-sm">{provider.name}</h4>
                    <span className="text-[11px] font-semibold text-teal-700 bg-teal-50 px-2 py-0.5 rounded border border-teal-200">
                      {provider.category}
                    </span>
                  </div>
                </div>

                <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider ${
                  provider.verificationStatus === 'Verified' ? 'bg-emerald-100 text-emerald-800 border border-emerald-300' :
                  provider.verificationStatus === 'Suspended' ? 'bg-rose-100 text-rose-800 border border-rose-300' :
                  'bg-amber-100 text-amber-800 border border-amber-300 animate-pulse'
                }`}>
                  {provider.verificationStatus}
                </span>
              </div>

              {/* Contact & Location */}
              <div className="space-y-1.5 text-xs text-slate-500 mb-4 bg-slate-50 p-3 rounded-xl border border-slate-100">
                <div className="flex items-center justify-between">
                  <span className="flex items-center gap-1.5">
                    <MapPin className="w-3.5 h-3.5 text-slate-400" />
                    <span>{provider.city}, Sri Lanka</span>
                  </span>
                  <span className="font-mono text-slate-400 text-[11px]">NIC: {provider.nic || 'Verified'}</span>
                </div>
                <div className="flex items-center justify-between">
                  <span className="flex items-center gap-1.5">
                    <Phone className="w-3.5 h-3.5 text-slate-400" />
                    <span>{provider.phone}</span>
                  </span>
                  <span className="text-[11px] text-slate-400">{provider.type}</span>
                </div>
              </div>

              {/* Stats Bar */}
              <div className="grid grid-cols-3 gap-2 text-center text-xs border-t border-b border-slate-100 py-2.5 mb-4">
                <div>
                  <span className="text-slate-400 text-[10px] block">Rating</span>
                  <div className="flex items-center justify-center space-x-1 text-amber-500 font-bold">
                    <Star className="w-3 h-3 fill-amber-400" />
                    <span>{provider.rating > 0 ? provider.rating.toFixed(1) : 'New'}</span>
                  </div>
                </div>
                <div>
                  <span className="text-slate-400 text-[10px] block">Jobs Done</span>
                  <span className="font-bold text-slate-800">{provider.jobsCompleted}</span>
                </div>
                <div>
                  <span className="text-slate-400 text-[10px] block">Wallet</span>
                  <span className="font-bold text-[#1B4D3E]">LKR {provider.walletBalance.toLocaleString()}</span>
                </div>
              </div>
            </div>

            {/* Actions */}
            <div className="space-y-2 pt-1">
              <div className="flex items-center space-x-2">
                <button
                  onClick={() => onInspectProvider(provider)}
                  className="flex-1 px-3 py-2 bg-slate-100 hover:bg-[#2D6A4F] hover:text-white text-slate-700 rounded-xl text-xs font-bold transition flex items-center justify-center gap-1.5 cursor-pointer"
                >
                  <FileCheck className="w-3.5 h-3.5" />
                  <span>Audit Credentials</span>
                </button>

                <button
                  onClick={() => onEditProvider && onEditProvider(provider)}
                  className="p-2 text-slate-500 hover:text-slate-800 hover:bg-slate-100 rounded-xl border border-slate-200 transition"
                  title="Edit Provider Details"
                >
                  <Briefcase className="w-4 h-4" />
                </button>
              </div>

              {provider.verificationStatus === 'Pending Verification' && (
                <div className="flex items-center space-x-2">
                  <button
                    onClick={() => onVerifyProvider(provider.id)}
                    className="flex-1 py-1.5 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl text-xs font-bold shadow-xs transition flex items-center justify-center space-x-1"
                  >
                    <CheckCircle className="w-3.5 h-3.5" />
                    <span>Approve & Verify</span>
                  </button>
                  <button
                    onClick={() => onRejectProvider && onRejectProvider(provider.id)}
                    className="px-3 py-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-xl text-xs font-bold transition flex items-center justify-center space-x-1"
                  >
                    <XCircle className="w-3.5 h-3.5" />
                    <span>Reject</span>
                  </button>
                </div>
              )}

              {provider.verificationStatus === 'Verified' && (
                <button
                  onClick={() => onSuspendProvider && onSuspendProvider(provider.id)}
                  className="w-full py-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-xl text-xs font-bold transition"
                >
                  Suspend Provider
                </button>
              )}

              {provider.verificationStatus === 'Suspended' && (
                <button
                  onClick={() => onReactivateProvider && onReactivateProvider(provider.id)}
                  className="w-full py-1.5 bg-emerald-50 hover:bg-emerald-100 text-emerald-700 border border-emerald-200 rounded-xl text-xs font-bold transition"
                >
                  Reactivate Account
                </button>
              )}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

