import React, { useState } from 'react';
import {
  Wallet,
  CheckCircle2,
  Clock,
  Search,
  Building,
  FileText,
  PlusCircle,
  Check,
  X,
  ChevronDown,
  ChevronUp,
} from 'lucide-react';

export default function WalletTopUpView({
  topUpRequests = [],
  providers = [],
  onReviewTopUp,
  onApproveTopUp,
  onRejectTopUp,
  onManualCredit,
}) {
  const [filterTab, setFilterTab] = useState('pending');
  const [searchQuery, setSearchQuery] = useState('');
  const [expandedIds, setExpandedIds] = useState({});
  const [manualCreditModalOpen, setManualCreditModalOpen] = useState(false);
  const [selectedProviderForCredit, setSelectedProviderForCredit] = useState(
    providers[0]?.id || ''
  );
  const [manualAmount, setManualAmount] = useState('');
  const [manualReason, setManualReason] = useState(
    'Performance bonus / wallet adjustment'
  );

  const toggleExpand = (id) => {
    setExpandedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const filteredRequests = topUpRequests.filter((req) => {
    if (filterTab === 'pending' && req.status !== 'Pending') return false;
    if (filterTab === 'approved' && req.status !== 'Approved') return false;
    if (filterTab === 'rejected' && req.status !== 'Rejected') return false;

    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchName = (req.providerName || '').toLowerCase().includes(q);
      const matchRef = (req.referenceNumber || '').toLowerCase().includes(q);
      const matchBank = (req.bankName || '').toLowerCase().includes(q);
      const matchCat = (req.category || '').toLowerCase().includes(q);
      if (!matchName && !matchRef && !matchBank && !matchCat) return false;
    }
    return true;
  });

  const pendingCount = topUpRequests.filter((r) => r.status === 'Pending').length;
  const approvedCount = topUpRequests.filter((r) => r.status === 'Approved').length;
  const totalApprovedSum = topUpRequests
    .filter((r) => r.status === 'Approved')
    .reduce((sum, r) => sum + (Number(r.amount) || 0), 0);

  const handleManualCreditSubmit = (e) => {
    e.preventDefault();
    const amt = parseFloat(manualAmount);
    if (!amt || amt <= 0) {
      alert('Please enter a valid amount');
      return;
    }
    onManualCredit(selectedProviderForCredit, amt, manualReason);
    setManualCreditModalOpen(false);
    setManualAmount('');
    alert(`Successfully credited LKR ${amt.toLocaleString()} to provider's wallet!`);
  };

  return (
    <div className="p-6 lg:p-8 space-y-6 max-w-7xl mx-auto">
      {/* Clean 3-Card Summary */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Pending Approval
            </span>
            <span className="text-2xl font-black text-amber-600 mt-1 block">
              {pendingCount} Requests
            </span>
          </div>
          <div className="p-3 rounded-xl bg-amber-50 text-amber-600">
            <Clock className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Total Approved
            </span>
            <span className="text-2xl font-black text-[#1B4D3E] mt-1 block">
              LKR {totalApprovedSum.toLocaleString()}
            </span>
            <span className="text-[11px] text-emerald-600 font-medium">
              {approvedCount} approved
            </span>
          </div>
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700">
            <CheckCircle2 className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-gradient-to-br from-[#173D2F] to-[#2D6A4F] text-white shadow-sm flex items-center justify-between gap-3">
          <div>
            <span className="text-xs font-bold text-emerald-200 uppercase tracking-wider block">
              Active Wallets
            </span>
            <span className="text-2xl font-black mt-1 block">
              {providers.length} Providers
            </span>
          </div>
          <button
            onClick={() => setManualCreditModalOpen(true)}
            className="px-3.5 py-2 bg-emerald-400 hover:bg-emerald-300 text-[#173D2F] font-bold rounded-xl text-xs flex items-center gap-1.5 transition cursor-pointer shrink-0"
          >
            <PlusCircle className="w-4 h-4" />
            <span>Add Credit</span>
          </button>
        </div>
      </div>

      {/* Simple Tabs & Search */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-center space-x-2 overflow-x-auto pb-1">
          {[
            { id: 'pending', label: `Pending (${pendingCount})` },
            { id: 'all', label: `All (${topUpRequests.length})` },
            { id: 'approved', label: 'Approved' },
            { id: 'rejected', label: 'Rejected' },
            { id: 'directory', label: 'Wallet Balances' },
          ].map((tab) => (
            <button
              key={tab.id}
              onClick={() => setFilterTab(tab.id)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition whitespace-nowrap cursor-pointer ${
                filterTab === tab.id
                  ? 'bg-[#2D6A4F] text-white shadow-xs'
                  : 'bg-white border border-slate-200 text-slate-600 hover:bg-slate-50'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>

        {filterTab !== 'directory' && (
          <div className="relative">
            <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search provider, ref #, bank..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="w-full sm:w-64 pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
            />
          </div>
        )}
      </div>

      {/* 1. Clean 4-Column Top-Up Requests Table with View More */}
      {filterTab !== 'directory' && (
        <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
                <tr>
                  <th className="py-3.5 px-4">Service Provider</th>
                  <th className="py-3.5 px-4">Amount</th>
                  <th className="py-3.5 px-4">Status</th>
                  <th className="py-3.5 px-4 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filteredRequests.length === 0 ? (
                  <tr>
                    <td colSpan={4} className="py-12 text-center text-slate-400">
                      No top-up requests found.
                    </td>
                  </tr>
                ) : (
                  filteredRequests.map((req) => {
                    const isExpanded = !!expandedIds[req.id];
                    return (
                      <React.Fragment key={req.id}>
                        <tr className="hover:bg-slate-50/70 transition">
                          <td className="py-3.5 px-4">
                            <div className="flex items-center space-x-3">
                              <img
                                src={
                                  req.avatar ||
                                  `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                                    req.providerName || 'P'
                                  )}`
                                }
                                alt={req.providerName}
                                onError={(e) => {
                                  e.currentTarget.onerror = null;
                                  e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                                    req.providerName || 'P'
                                  )}`;
                                }}
                                className="w-9 h-9 rounded-full object-cover ring-1 ring-slate-200 shrink-0"
                              />
                              <div>
                                <span className="font-bold text-slate-800 block">
                                  {req.providerName}
                                </span>
                                <span className="text-[11px] text-slate-400">
                                  {req.requestedAt || 'Recent'}
                                </span>
                              </div>
                            </div>
                          </td>

                          <td className="py-3.5 px-4">
                            <span className="font-black text-sm text-[#1B4D3E]">
                              LKR {(Number(req.amount) || 0).toLocaleString()}
                            </span>
                          </td>

                          <td className="py-3.5 px-4">
                            <span
                              className={`px-2.5 py-1 rounded-full text-[10.5px] font-bold ${
                                req.status === 'Approved'
                                  ? 'bg-emerald-100 text-emerald-800'
                                  : req.status === 'Rejected'
                                  ? 'bg-rose-100 text-rose-800'
                                  : 'bg-amber-100 text-amber-800'
                              }`}
                            >
                              {req.status}
                            </span>
                          </td>

                          <td className="py-3.5 px-4 text-right">
                            <div className="flex items-center justify-end space-x-1.5">
                              <button
                                onClick={() => toggleExpand(req.id)}
                                className="px-2.5 py-1 bg-emerald-50 hover:bg-emerald-100 text-[#2D6A4F] rounded-lg text-[11px] font-bold transition inline-flex items-center gap-1 cursor-pointer"
                              >
                                <span>{isExpanded ? 'Show Less' : 'View More'}</span>
                                {isExpanded ? (
                                  <ChevronUp className="w-3.5 h-3.5" />
                                ) : (
                                  <ChevronDown className="w-3.5 h-3.5" />
                                )}
                              </button>

                              {req.status === 'Pending' && (
                                <>
                                  <button
                                    onClick={() => onApproveTopUp(req.id)}
                                    className="px-2.5 py-1 bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg font-bold text-[11px] inline-flex items-center gap-1 transition cursor-pointer"
                                  >
                                    <Check className="w-3.5 h-3.5" />
                                    <span>Approve</span>
                                  </button>
                                  <button
                                    onClick={() => {
                                      const reason = window.prompt(
                                        `Reject top-up request ${req.referenceNumber} for ${req.providerName}? Enter reason:`,
                                        'Invalid deposit slip or unverified transaction'
                                      );
                                      if (reason && reason.trim()) {
                                        onRejectTopUp(req.id, reason.trim());
                                      }
                                    }}
                                    className="p-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-lg transition cursor-pointer"
                                    title="Reject"
                                  >
                                    <X className="w-3.5 h-3.5" />
                                  </button>
                                </>
                              )}
                            </div>
                          </td>
                        </tr>

                        {isExpanded && (
                          <tr className="bg-slate-50/80">
                            <td colSpan={4} className="px-6 py-4">
                              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 items-center text-xs">
                                <div>
                                  <span className="text-[10px] font-bold uppercase text-slate-400 block">
                                    Bank &amp; Reference
                                  </span>
                                  <span className="font-semibold text-slate-800 flex items-center gap-1 mt-1">
                                    <Building className="w-3.5 h-3.5 text-slate-400" />
                                    {req.bankName || 'Bank Transfer'}
                                  </span>
                                  <span className="font-mono text-[11px] text-emerald-700 block mt-0.5">
                                    Ref: {req.referenceNumber || '—'}
                                  </span>
                                </div>

                                <div>
                                  <span className="text-[10px] font-bold uppercase text-slate-400 block">
                                    Provider Details
                                  </span>
                                  <span className="text-slate-700 font-semibold block mt-1">
                                    {req.category || 'Service Provider'}
                                  </span>
                                  <span className="text-[11px] text-slate-500 block mt-0.5">
                                    {req.providerPhone || '—'}
                                  </span>
                                </div>

                                <div>
                                  <span className="text-[10px] font-bold uppercase text-slate-400 block">
                                    Current Wallet &amp; ID
                                  </span>
                                  <span className="font-bold text-[#1B4D3E] block mt-1">
                                    LKR {(req.currentWalletBalance || 0).toLocaleString()}
                                  </span>
                                  <span className="text-[11px] text-slate-400 font-mono block mt-0.5">
                                    ID: {req.id}
                                  </span>
                                </div>

                                <div className="flex sm:justify-end">
                                  <button
                                    onClick={() => onReviewTopUp(req)}
                                    className="px-3.5 py-2 bg-white hover:bg-slate-100 text-slate-700 border border-slate-200 rounded-xl font-bold text-xs inline-flex items-center gap-1.5 transition cursor-pointer shadow-xs"
                                  >
                                    <FileText className="w-3.5 h-3.5 text-[#2D6A4F]" />
                                    <span>View Deposit Slip</span>
                                  </button>
                                </div>
                              </div>
                            </td>
                          </tr>
                        )}
                      </React.Fragment>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* 2. Clean 4-Column Provider Wallet Balances Directory */}
      {filterTab === 'directory' && (
        <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
                <tr>
                  <th className="py-3.5 px-4">Service Provider</th>
                  <th className="py-3.5 px-4">Wallet Balance</th>
                  <th className="py-3.5 px-4">Status</th>
                  <th className="py-3.5 px-4 text-right">Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {providers.length === 0 ? (
                  <tr>
                    <td colSpan={4} className="py-12 text-center text-slate-400">
                      No providers found.
                    </td>
                  </tr>
                ) : (
                  providers.map((p) => (
                    <tr key={p.id} className="hover:bg-slate-50/70 transition">
                      <td className="py-3.5 px-4">
                        <div className="flex items-center space-x-3">
                          <img
                            src={
                              p.avatar ||
                              `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                                p.name || 'P'
                              )}`
                            }
                            alt={p.name}
                            onError={(e) => {
                              e.currentTarget.onerror = null;
                              e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                                p.name || 'P'
                              )}`;
                            }}
                            className="w-9 h-9 rounded-full object-cover ring-1 ring-slate-200"
                          />
                          <div>
                            <span className="font-bold text-slate-800 block">{p.name}</span>
                            <span className="text-[11px] text-slate-400">
                              {p.category} • {p.city}
                            </span>
                          </div>
                        </div>
                      </td>

                      <td className="py-3.5 px-4">
                        <span className="font-extrabold text-sm text-[#1B4D3E]">
                          LKR {(p.walletBalance || 0).toLocaleString()}
                        </span>
                      </td>

                      <td className="py-3.5 px-4">
                        <span
                          className={`px-2.5 py-0.5 rounded-full text-[10px] font-bold ${
                            p.verificationStatus === 'Verified'
                              ? 'bg-emerald-100 text-emerald-800'
                              : 'bg-amber-100 text-amber-800'
                          }`}
                        >
                          {p.verificationStatus === 'Pending Verification'
                            ? 'Pending'
                            : p.verificationStatus}
                        </span>
                      </td>

                      <td className="py-3.5 px-4 text-right">
                        <button
                          onClick={() => {
                            setSelectedProviderForCredit(p.id);
                            setManualCreditModalOpen(true);
                          }}
                          className="px-3 py-1.5 bg-slate-100 hover:bg-[#2D6A4F] hover:text-white rounded-lg text-slate-700 font-bold text-xs transition cursor-pointer"
                        >
                          Adjust Balance
                        </button>
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Manual Credit Modal */}
      {manualCreditModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/60 backdrop-blur-sm">
          <div className="bg-white w-full max-w-md rounded-2xl shadow-2xl border border-slate-200 overflow-hidden">
            <div className="bg-gradient-to-r from-[#173D2F] to-[#2D6A4F] px-6 py-4 text-white flex items-center justify-between">
              <h3 className="text-base font-bold">Manual Wallet Credit</h3>
              <button
                onClick={() => setManualCreditModalOpen(false)}
                className="text-emerald-200 hover:text-white cursor-pointer"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <form onSubmit={handleManualCreditSubmit} className="p-6 space-y-4">
              <div>
                <label className="text-xs font-bold text-slate-700 block mb-1">
                  Service Provider
                </label>
                <select
                  value={selectedProviderForCredit}
                  onChange={(e) => setSelectedProviderForCredit(e.target.value)}
                  className="w-full p-2.5 bg-slate-50 border border-slate-200 rounded-xl text-xs text-slate-800 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
                >
                  {providers.map((p) => (
                    <option key={p.id} value={p.id}>
                      {p.name} ({p.category}) — LKR {(p.walletBalance || 0).toLocaleString()}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="text-xs font-bold text-slate-700 block mb-1">
                  Amount (LKR)
                </label>
                <input
                  type="number"
                  placeholder="e.g. 5000"
                  value={manualAmount}
                  onChange={(e) => setManualAmount(e.target.value)}
                  className="w-full p-2.5 bg-white border border-slate-200 rounded-xl text-sm font-bold text-[#1B4D3E] focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
                  required
                />
              </div>

              <div>
                <label className="text-xs font-bold text-slate-700 block mb-1">
                  Reason / Note
                </label>
                <input
                  type="text"
                  value={manualReason}
                  onChange={(e) => setManualReason(e.target.value)}
                  placeholder="Reason for adjustment"
                  className="w-full p-2.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-800 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
                  required
                />
              </div>

              <div className="pt-2 flex justify-end space-x-2">
                <button
                  type="button"
                  onClick={() => setManualCreditModalOpen(false)}
                  className="px-4 py-2 text-xs font-medium text-slate-600 hover:text-slate-800 cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="px-5 py-2 bg-[#2D6A4F] hover:bg-[#1B4D3E] text-white rounded-xl text-xs font-bold shadow transition cursor-pointer"
                >
                  Credit Wallet
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
