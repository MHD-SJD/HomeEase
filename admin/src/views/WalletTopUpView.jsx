import React, { useState } from 'react';
import {
  Wallet,
  CheckCircle2,
  XCircle,
  Clock,
  Search,
  Filter,
  Eye,
  Building,
  FileText,
  AlertCircle,
  PlusCircle,
  ArrowUpRight,
  Download,
  Check,
  X
} from 'lucide-react';

export default function WalletTopUpView({
  topUpRequests,
  providers,
  onReviewTopUp,
  onApproveTopUp,
  onRejectTopUp,
  onManualCredit,
}) {
  const [filterTab, setFilterTab] = useState('pending'); // 'pending', 'all', 'approved', 'rejected', 'directory'
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedBank, setSelectedBank] = useState('All');
  const [manualCreditModalOpen, setManualCreditModalOpen] = useState(false);
  const [selectedProviderForCredit, setSelectedProviderForCredit] = useState(providers[0]?.id || '');
  const [manualAmount, setManualAmount] = useState('');
  const [manualReason, setManualReason] = useState('Good performance bonus / platform compensation');

  // Filter requests
  const filteredRequests = topUpRequests.filter((req) => {
    // Tab filter
    if (filterTab === 'pending' && req.status !== 'Pending') return false;
    if (filterTab === 'approved' && req.status !== 'Approved') return false;
    if (filterTab === 'rejected' && req.status !== 'Rejected') return false;

    // Bank filter
    if (selectedBank !== 'All' && !req.bankName.toLowerCase().includes(selectedBank.toLowerCase())) return false;

    // Search query
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchName = req.providerName.toLowerCase().includes(q);
      const matchRef = req.referenceNumber.toLowerCase().includes(q);
      const matchPhone = req.providerPhone.includes(q);
      const matchCat = req.category.toLowerCase().includes(q);
      if (!matchName && !matchRef && !matchPhone && !matchCat) return false;
    }
    return true;
  });

  const pendingCount = topUpRequests.filter((r) => r.status === 'Pending').length;
  const approvedCount = topUpRequests.filter((r) => r.status === 'Approved').length;
  const totalApprovedSum = topUpRequests
    .filter((r) => r.status === 'Approved')
    .reduce((sum, r) => sum + r.amount, 0);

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
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Top Banner Stats */}
      <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-2">
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Pending Review</span>
            <div className="p-2 rounded-xl bg-amber-50 text-amber-700">
              <Clock className="w-4.5 h-4.5" />
            </div>
          </div>
          <div className="text-2xl font-black text-amber-600">{pendingCount} Requests</div>
          <p className="text-xs text-slate-400 mt-1">Requires bank slip verification</p>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-2">
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Total Approved Value</span>
            <div className="p-2 rounded-xl bg-emerald-50 text-emerald-700">
              <CheckCircle2 className="w-4.5 h-4.5" />
            </div>
          </div>
          <div className="text-2xl font-black text-[#1B4D3E]">
            LKR {totalApprovedSum.toLocaleString()}
          </div>
          <p className="text-xs text-emerald-600 font-medium mt-1">{approvedCount} approvals processed</p>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <div className="flex items-center justify-between mb-2">
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider">Active Wallets</span>
            <div className="p-2 rounded-xl bg-teal-50 text-teal-700">
              <Wallet className="w-4.5 h-4.5" />
            </div>
          </div>
          <div className="text-2xl font-black text-[#1A3C5E]">{providers.length} Providers</div>
          <p className="text-xs text-slate-400 mt-1">Ready for reverse bid postings</p>
        </div>

        <div className="p-5 rounded-2xl bg-gradient-to-br from-[#173D2F] to-[#2D6A4F] text-white shadow-md shadow-emerald-950/20 flex flex-col justify-between">
          <div>
            <span className="text-xs font-bold text-emerald-200/80 uppercase tracking-wider block">Admin Wallet Control</span>
            <p className="text-xs text-emerald-100/90 mt-1">
              Top-up approval automatically increments the provider's in-app balance and unlocks quotation submissions.
            </p>
          </div>
          <button
            onClick={() => setManualCreditModalOpen(true)}
            className="mt-3 px-3 py-1.5 bg-emerald-500 hover:bg-emerald-400 text-[#173D2F] font-bold rounded-xl text-xs flex items-center justify-center gap-1.5 transition cursor-pointer"
          >
            <PlusCircle className="w-4 h-4" />
            <span>Manual Wallet Adjustment</span>
          </button>
        </div>
      </div>

      {/* Main Tabs Navigation */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-slate-200 pb-3">
        <div className="flex items-center space-x-2 overflow-x-auto">
          <button
            onClick={() => setFilterTab('pending')}
            className={`px-4 py-2 rounded-xl text-xs font-bold transition flex items-center gap-1.5 ${
              filterTab === 'pending'
                ? 'bg-[#2D6A4F] text-white shadow-sm'
                : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            <span>Pending Approvals</span>
            {pendingCount > 0 && (
              <span className="px-1.5 py-0.2 rounded-full text-[10px] bg-amber-400 text-[#173D2F] font-black">
                {pendingCount}
              </span>
            )}
          </button>

          <button
            onClick={() => setFilterTab('all')}
            className={`px-4 py-2 rounded-xl text-xs font-bold transition ${
              filterTab === 'all'
                ? 'bg-[#2D6A4F] text-white shadow-sm'
                : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            All Requests ({topUpRequests.length})
          </button>

          <button
            onClick={() => setFilterTab('approved')}
            className={`px-4 py-2 rounded-xl text-xs font-bold transition ${
              filterTab === 'approved'
                ? 'bg-[#2D6A4F] text-white shadow-sm'
                : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            Approved History
          </button>

          <button
            onClick={() => setFilterTab('rejected')}
            className={`px-4 py-2 rounded-xl text-xs font-bold transition ${
              filterTab === 'rejected'
                ? 'bg-[#2D6A4F] text-white shadow-sm'
                : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            Rejected
          </button>

          <button
            onClick={() => setFilterTab('directory')}
            className={`px-4 py-2 rounded-xl text-xs font-bold transition flex items-center gap-1.5 ${
              filterTab === 'directory'
                ? 'bg-[#1A3C5E] text-white shadow-sm'
                : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
            }`}
          >
            <Wallet className="w-3.5 h-3.5" />
            <span>Provider Wallet Balances Directory</span>
          </button>
        </div>

        {/* Search & Filter Inputs for Requests */}
        {filterTab !== 'directory' && (
          <div className="flex items-center space-x-2">
            <select
              value={selectedBank}
              onChange={(e) => setSelectedBank(e.target.value)}
              className="px-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
            >
              <option value="All">All Banks</option>
              <option value="Commercial">Commercial Bank</option>
              <option value="Sampath">Sampath Bank</option>
              <option value="BOC">Bank of Ceylon</option>
              <option value="HNB">Hatton National Bank</option>
            </select>

            <div className="relative">
              <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
              <input
                type="text"
                placeholder="Search ref # or provider..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
              />
            </div>
          </div>
        )}
      </div>

      {/* Content Condition 1: Requests Table */}
      {filterTab !== 'directory' && (
        <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
                <tr>
                  <th className="py-3.5 px-4">Request ID & Date</th>
                  <th className="py-3.5 px-4">Service Provider</th>
                  <th className="py-3.5 px-4">Top-Up Amount</th>
                  <th className="py-3.5 px-4">Bank & Reference #</th>
                  <th className="py-3.5 px-4">Deposit Proof</th>
                  <th className="py-3.5 px-4">Status</th>
                  <th className="py-3.5 px-4 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {filteredRequests.length > 0 ? (
                  filteredRequests.map((req) => (
                    <tr key={req.id} className="hover:bg-slate-50/70 transition">
                      {/* ID and Date */}
                      <td className="py-3.5 px-4">
                        <span className="font-bold text-slate-800 font-mono block">{req.id}</span>
                        <span className="text-[11px] text-slate-400">{req.requestedAt}</span>
                      </td>

                      {/* Provider */}
                      <td className="py-3.5 px-4">
                        <div className="flex items-center space-x-3">
                          <img
                            src={req.avatar}
                            alt={req.providerName}
                            className="w-9 h-9 rounded-full object-cover ring-1 ring-slate-200"
                          />
                          <div>
                            <span className="font-bold text-slate-800 block">{req.providerName}</span>
                            <span className="text-[11px] text-slate-500">
                              {req.category} • {req.providerPhone}
                            </span>
                          </div>
                        </div>
                      </td>

                      {/* Amount */}
                      <td className="py-3.5 px-4">
                        <span className="font-black text-sm text-[#1B4D3E] block">
                          LKR {req.amount.toLocaleString()}
                        </span>
                        <span className="text-[10px] text-slate-400">
                          Cur: LKR {(req.currentWalletBalance || 0).toLocaleString()}
                        </span>
                      </td>

                      {/* Bank & Ref */}
                      <td className="py-3.5 px-4">
                        <div className="flex items-center space-x-1.5 text-slate-700 font-semibold">
                          <Building className="w-3.5 h-3.5 text-slate-400" />
                          <span>{req.bankName}</span>
                        </div>
                        <span className="font-mono text-[11px] text-emerald-800 bg-emerald-50 px-1 py-0.5 rounded border border-emerald-200 inline-block mt-0.5">
                          {req.referenceNumber}
                        </span>
                      </td>

                      {/* Deposit Proof */}
                      <td className="py-3.5 px-4">
                        <button
                          onClick={() => onReviewTopUp(req)}
                          className="flex items-center space-x-1.5 px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-slate-200 text-slate-700 font-medium transition cursor-pointer"
                        >
                          <FileText className="w-3.5 h-3.5 text-[#2D6A4F]" />
                          <span>View Slip</span>
                        </button>
                      </td>

                      {/* Status */}
                      <td className="py-3.5 px-4">
                        <span className={`px-2.5 py-1 rounded-full text-[10px] font-bold uppercase tracking-wider inline-block ${
                          req.status === 'Approved' ? 'bg-emerald-100 text-emerald-800 border border-emerald-300' :
                          req.status === 'Rejected' ? 'bg-rose-100 text-rose-800 border border-rose-300' :
                          'bg-amber-100 text-amber-800 border border-amber-300 animate-pulse'
                        }`}>
                          {req.status}
                        </span>
                      </td>

                      {/* Actions */}
                      <td className="py-3.5 px-4 text-right">
                        {req.status === 'Pending' ? (
                          <div className="flex items-center justify-end space-x-2">
                            <button
                              onClick={() => onReviewTopUp(req)}
                              title="Audit Deposit Slip"
                              className="px-2.5 py-1.5 bg-slate-100 hover:bg-slate-200 text-slate-700 rounded-lg font-bold text-xs transition"
                            >
                              Audit
                            </button>
                            <button
                              onClick={() => onApproveTopUp(req.id)}
                              title="Instantly Approve and Credit Wallet"
                              className="px-3 py-1.5 bg-emerald-700 hover:bg-emerald-800 text-white rounded-lg font-bold text-xs shadow-xs flex items-center gap-1 transition"
                            >
                              <Check className="w-3.5 h-3.5" />
                              <span>Approve</span>
                            </button>
                            <button
                              onClick={() => {
                                const reason = window.prompt(`Reject top-up request ${req.referenceNumber} for ${req.providerName}? Enter rejection reason:`, 'Invalid bank slip or unverified transaction');
                                if (reason && reason.trim()) {
                                  onRejectTopUp(req.id, reason.trim());
                                }
                              }}
                              title="Reject Request"
                              className="px-2 py-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-lg font-bold text-xs transition"
                            >
                              <X className="w-3.5 h-3.5" />
                            </button>
                          </div>
                        ) : (
                          <button
                            onClick={() => onReviewTopUp(req)}
                            className="px-3 py-1 text-slate-500 hover:text-slate-800 font-semibold"
                          >
                            Details
                          </button>
                        )}
                      </td>
                    </tr>
                  ))
                ) : (
                  <tr>
                    <td colSpan={7} className="py-12 text-center text-slate-400">
                      No top-up requests found matching your filter criteria.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Content Condition 2: Provider Wallet Balances Directory */}
      {filterTab === 'directory' && (
        <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
          <div className="p-4 bg-slate-50 border-b border-slate-200 flex items-center justify-between">
            <div>
              <h4 className="font-bold text-[#1A3C5E] text-sm">Provider Wallet Balances Directory</h4>
              <p className="text-xs text-slate-500">Live balance audit for all verified service providers and caregivers</p>
            </div>
            <button
              onClick={() => setManualCreditModalOpen(true)}
              className="px-4 py-2 bg-[#2D6A4F] hover:bg-[#1B4D3E] text-white rounded-xl text-xs font-bold shadow-xs flex items-center gap-1.5 transition"
            >
              <PlusCircle className="w-4 h-4" />
              <span>Credit Provider Wallet</span>
            </button>
          </div>

          <div className="overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
                <tr>
                  <th className="py-3 px-4">Provider</th>
                  <th className="py-3 px-4">Specialty & City</th>
                  <th className="py-3 px-4">Jobs Done</th>
                  <th className="py-3 px-4">Current Wallet Balance</th>
                  <th className="py-3 px-4">Status</th>
                  <th className="py-3 px-4 text-right">Quick Action</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {providers.map((p) => (
                  <tr key={p.id} className="hover:bg-slate-50/70 transition">
                    <td className="py-3 px-4">
                      <div className="flex items-center space-x-3">
                        <img src={p.avatar} alt={p.name} className="w-9 h-9 rounded-full object-cover ring-1 ring-slate-200" />
                        <div>
                          <span className="font-bold text-slate-800 block">{p.name}</span>
                          <span className="text-[11px] text-slate-400 font-mono">ID: {p.id}</span>
                        </div>
                      </div>
                    </td>
                    <td className="py-3 px-4">
                      <span className="font-semibold text-slate-700 block">{p.category}</span>
                      <span className="text-[11px] text-slate-400">{p.city}</span>
                    </td>
                    <td className="py-3 px-4">
                      <span className="font-bold text-slate-800">{p.jobsCompleted}</span>
                      <span className="text-slate-400 text-[11px]"> completed</span>
                    </td>
                    <td className="py-3 px-4">
                      <span className="font-extrabold text-sm text-[#1B4D3E]">
                        LKR {p.walletBalance.toLocaleString()}
                      </span>
                    </td>
                    <td className="py-3 px-4">
                      <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold ${
                        p.verificationStatus === 'Verified' ? 'bg-emerald-100 text-emerald-800' : 'bg-amber-100 text-amber-800'
                      }`}>
                        {p.verificationStatus}
                      </span>
                    </td>
                    <td className="py-3 px-4 text-right">
                      <button
                        onClick={() => {
                          setSelectedProviderForCredit(p.id);
                          setManualCreditModalOpen(true);
                        }}
                        className="px-3 py-1 bg-slate-100 hover:bg-[#2D6A4F] hover:text-white rounded-lg text-slate-700 font-bold text-xs transition"
                      >
                        Adjust Balance
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Manual Credit Modal */}
      {manualCreditModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/60 backdrop-blur-sm animate-fade-in">
          <div className="bg-white w-full max-w-md rounded-2xl shadow-2xl border border-slate-200 overflow-hidden">
            <div className="bg-gradient-to-r from-[#173D2F] to-[#2D6A4F] px-6 py-4 text-white flex items-center justify-between">
              <h3 className="text-base font-bold">Manual Wallet Credit / Adjustment</h3>
              <button onClick={() => setManualCreditModalOpen(false)} className="text-emerald-200 hover:text-white">
                <X className="w-5 h-5" />
              </button>
            </div>

            <form onSubmit={handleManualCreditSubmit} className="p-6 space-y-4">
              <div>
                <label className="text-xs font-bold text-slate-700 block mb-1">Select Service Provider</label>
                <select
                  value={selectedProviderForCredit}
                  onChange={(e) => setSelectedProviderForCredit(e.target.value)}
                  className="w-full p-2.5 bg-slate-50 border border-slate-200 rounded-xl text-xs text-slate-800 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
                >
                  {providers.map((p) => (
                    <option key={p.id} value={p.id}>
                      {p.name} ({p.category} - {p.city}) - Current Bal: LKR {p.walletBalance.toLocaleString()}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="text-xs font-bold text-slate-700 block mb-1">Credit Amount (LKR)</label>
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
                <label className="text-xs font-bold text-slate-700 block mb-1">Reason / Audit Trail Note</label>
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
                  className="px-4 py-2 text-xs font-medium text-slate-600 hover:text-slate-800"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="px-5 py-2 bg-[#2D6A4F] hover:bg-[#1B4D3E] text-white rounded-xl text-xs font-bold shadow transition"
                >
                  Credit Provider
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

