import React, { useState } from 'react';
import {
  ShieldCheck,
  ShieldAlert,
  Search,
  CheckCircle,
  XCircle,
  Star,
  MapPin,
  FileCheck,
  Phone,
  Edit2,
  ChevronDown,
  ChevronUp,
} from 'lucide-react';

export default function ProvidersView({
  providers = [],
  onInspectProvider,
  onVerifyProvider,
  onRejectProvider,
  onSuspendProvider,
  onReactivateProvider,
  onEditProvider,
}) {
  const [activeFilter, setActiveFilter] = useState('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [expandedIds, setExpandedIds] = useState({});

  const toggleExpand = (id) => {
    setExpandedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const filteredProviders = providers.filter((p) => {
    if (activeFilter === 'pending' && p.verificationStatus !== 'Pending Verification') return false;
    if (activeFilter === 'verified' && p.verificationStatus !== 'Verified') return false;
    if (activeFilter === 'suspended' && p.verificationStatus !== 'Suspended') return false;

    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchName = (p.name || '').toLowerCase().includes(q);
      const matchCat = (p.category || '').toLowerCase().includes(q);
      const matchPhone = (p.phone || '').includes(q);
      const matchCity = (p.city || '').toLowerCase().includes(q);
      if (!matchName && !matchCat && !matchPhone && !matchCity) return false;
    }
    return true;
  });

  const pendingCount = providers.filter((p) => p.verificationStatus === 'Pending Verification').length;
  const verifiedCount = providers.filter((p) => p.verificationStatus === 'Verified').length;
  const suspendedCount = providers.filter((p) => p.verificationStatus === 'Suspended').length;

  return (
    <div className="p-6 lg:p-8 space-y-6 max-w-7xl mx-auto">
      {/* Clean 3-Card Summary */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Verified Providers
            </span>
            <span className="text-2xl font-black text-emerald-700 mt-1 block">{verifiedCount}</span>
          </div>
          <div className="p-3 bg-emerald-50 text-emerald-600 rounded-xl">
            <ShieldCheck className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Pending Verification
            </span>
            <span className="text-2xl font-black text-amber-600 mt-1 block">{pendingCount}</span>
          </div>
          <div className="p-3 bg-amber-50 text-amber-600 rounded-xl">
            <FileCheck className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Suspended
            </span>
            <span className="text-2xl font-black text-rose-600 mt-1 block">{suspendedCount}</span>
          </div>
          <div className="p-3 bg-rose-50 text-rose-600 rounded-xl">
            <ShieldAlert className="w-5 h-5" />
          </div>
        </div>
      </div>

      {/* Simple Filter Pills & Search */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-center space-x-2 overflow-x-auto pb-1">
          {[
            { id: 'all', label: `All (${providers.length})` },
            { id: 'pending', label: `Pending (${pendingCount})` },
            { id: 'verified', label: `Verified (${verifiedCount})` },
            { id: 'suspended', label: `Suspended (${suspendedCount})` },
          ].map((tab) => (
            <button
              key={tab.id}
              onClick={() => setActiveFilter(tab.id)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition whitespace-nowrap cursor-pointer ${
                activeFilter === tab.id
                  ? 'bg-[#2D6A4F] text-white shadow-xs'
                  : 'bg-white border border-slate-200 text-slate-600 hover:bg-slate-50'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>

        <div className="relative">
          <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search name, category, city..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full sm:w-64 pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Clean Providers Grid with View More */}
      {filteredProviders.length === 0 ? (
        <div className="p-12 text-center bg-white rounded-2xl border border-slate-200 text-xs text-slate-400">
          No service providers found.
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
          {filteredProviders.map((provider) => {
            const isExpanded = !!expandedIds[provider.id];
            return (
              <div
                key={provider.id}
                className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition flex flex-col justify-between"
              >
                <div>
                  {/* Compact Header */}
                  <div className="flex items-start justify-between gap-2 mb-3">
                    <div className="flex items-center space-x-3 min-w-0">
                      <div className="relative shrink-0">
                        <img
                          src={
                            provider.avatar ||
                            `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                              provider.name || 'P'
                            )}`
                          }
                          alt={provider.name}
                          onError={(e) => {
                            e.currentTarget.onerror = null;
                            e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                              provider.name || 'P'
                            )}`;
                          }}
                          className="w-11 h-11 rounded-full object-cover ring-2 ring-slate-100"
                        />
                        <span
                          className={`absolute bottom-0 right-0 w-3 h-3 rounded-full border-2 border-white ${
                            provider.isOnline ? 'bg-emerald-500' : 'bg-slate-300'
                          }`}
                        />
                      </div>
                      <div className="min-w-0">
                        <h4 className="font-bold text-slate-800 text-sm truncate">
                          {provider.name}
                        </h4>
                        <span className="text-[11px] font-semibold text-teal-700 bg-teal-50 px-2 py-0.5 rounded inline-block mt-0.5">
                          {provider.category}
                        </span>
                      </div>
                    </div>

                    <span
                      className={`px-2 py-0.5 rounded-full text-[10px] font-bold shrink-0 ${
                        provider.verificationStatus === 'Verified'
                          ? 'bg-emerald-100 text-emerald-800'
                          : provider.verificationStatus === 'Suspended'
                          ? 'bg-rose-100 text-rose-800'
                          : 'bg-amber-100 text-amber-800'
                      }`}
                    >
                      {provider.verificationStatus === 'Pending Verification'
                        ? 'Pending'
                        : provider.verificationStatus}
                    </span>
                  </div>

                  {/* Essential 1-Line Contact & View More Toggle */}
                  <div className="flex items-center justify-between text-xs text-slate-500 bg-slate-50 px-3 py-2 rounded-xl mb-3">
                    <span className="flex items-center gap-1.5 truncate">
                      <MapPin className="w-3.5 h-3.5 text-slate-400 shrink-0" />
                      <span className="truncate">{provider.city || 'Sri Lanka'}</span>
                    </span>
                    <button
                      onClick={() => toggleExpand(provider.id)}
                      className="text-[11px] font-bold text-[#2D6A4F] inline-flex items-center gap-0.5 shrink-0 ml-2 cursor-pointer"
                    >
                      <span>{isExpanded ? 'Show Less' : 'View More'}</span>
                      {isExpanded ? (
                        <ChevronUp className="w-3.5 h-3.5" />
                      ) : (
                        <ChevronDown className="w-3.5 h-3.5" />
                      )}
                    </button>
                  </div>

                  {/* Expandable Extra Details */}
                  {isExpanded && (
                    <div className="space-y-3 mb-3">
                      <div className="space-y-1 text-xs text-slate-600 px-1">
                        <div className="flex items-center justify-between">
                          <span className="flex items-center gap-1.5">
                            <Phone className="w-3.5 h-3.5 text-slate-400" />
                            <span>{provider.phone || '—'}</span>
                          </span>
                          <span className="font-mono text-[11px] text-slate-400">
                            NIC: {provider.nic || '—'}
                          </span>
                        </div>
                      </div>

                      <div className="grid grid-cols-3 gap-2 text-center text-xs bg-slate-50 rounded-xl p-2.5 border border-slate-100">
                        <div>
                          <span className="text-slate-400 text-[10px] block">Rating</span>
                          <div className="flex items-center justify-center space-x-1 text-amber-500 font-bold">
                            <Star className="w-3 h-3 fill-amber-400" />
                            <span>{provider.rating > 0 ? provider.rating.toFixed(1) : 'New'}</span>
                          </div>
                        </div>
                        <div>
                          <span className="text-slate-400 text-[10px] block">Jobs</span>
                          <span className="font-bold text-slate-800">{provider.jobsCompleted || 0}</span>
                        </div>
                        <div>
                          <span className="text-slate-400 text-[10px] block">Wallet</span>
                          <span className="font-bold text-[#1B4D3E]">
                            LKR {(provider.walletBalance || 0).toLocaleString()}
                          </span>
                        </div>
                      </div>
                    </div>
                  )}
                </div>

                {/* Clean Actions */}
                <div className="space-y-2 pt-1">
                  <div className="flex items-center space-x-2">
                    <button
                      onClick={() => onInspectProvider(provider)}
                      className="flex-1 px-3 py-2 bg-slate-100 hover:bg-[#2D6A4F] hover:text-white text-slate-700 rounded-xl text-xs font-bold transition flex items-center justify-center gap-1.5 cursor-pointer"
                    >
                      <FileCheck className="w-3.5 h-3.5" />
                      <span>View Verification</span>
                    </button>

                    <button
                      onClick={() => onEditProvider && onEditProvider(provider)}
                      className="p-2 text-slate-500 hover:text-slate-800 hover:bg-slate-100 rounded-xl border border-slate-200 transition cursor-pointer"
                      title="Edit Provider"
                    >
                      <Edit2 className="w-4 h-4" />
                    </button>
                  </div>

                  {provider.verificationStatus === 'Pending Verification' && (
                    <div className="flex items-center space-x-2">
                      <button
                        onClick={() => onVerifyProvider(provider.id)}
                        className="flex-1 py-1.5 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl text-xs font-bold transition flex items-center justify-center gap-1 cursor-pointer"
                      >
                        <CheckCircle className="w-3.5 h-3.5" />
                        <span>Approve</span>
                      </button>
                      <button
                        onClick={() => onRejectProvider && onRejectProvider(provider.id)}
                        className="px-3 py-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-xl text-xs font-bold transition flex items-center justify-center gap-1 cursor-pointer"
                      >
                        <XCircle className="w-3.5 h-3.5" />
                        <span>Reject</span>
                      </button>
                    </div>
                  )}

                  {provider.verificationStatus === 'Verified' && (
                    <button
                      onClick={() => onSuspendProvider && onSuspendProvider(provider.id)}
                      className="w-full py-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-xl text-xs font-bold transition cursor-pointer"
                    >
                      Suspend Provider
                    </button>
                  )}

                  {provider.verificationStatus === 'Suspended' && (
                    <button
                      onClick={() => onReactivateProvider && onReactivateProvider(provider.id)}
                      className="w-full py-1.5 bg-emerald-50 hover:bg-emerald-100 text-emerald-700 border border-emerald-200 rounded-xl text-xs font-bold transition cursor-pointer"
                    >
                      Reactivate Account
                    </button>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
