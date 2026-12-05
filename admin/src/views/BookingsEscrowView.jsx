import React, { useState } from 'react';
import {
  CalendarCheck,
  ShieldCheck,
  Clock,
  CheckCircle2,
  AlertTriangle,
  RefreshCw,
  Search,
  Filter,
  DollarSign,
  User,
  ArrowRight,
  ShieldAlert,
  Zap
} from 'lucide-react';

export default function BookingsEscrowView({
  bookings,
  onReleaseEscrow,
  onRefundCustomer,
  onAutoReassign,
}) {
  const [filterStatus, setFilterStatus] = useState('All');
  const [searchQuery, setSearchQuery] = useState('');

  const filteredBookings = bookings.filter((b) => {
    if (filterStatus === 'Held' && b.escrowStatus !== 'Held in Escrow') return false;
    if (filterStatus === 'Released' && b.escrowStatus !== 'Released to Provider') return false;
    if (filterStatus === 'Disputed' && b.escrowStatus !== 'Disputed') return false;
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchCust = (b.customerName || '').toLowerCase().includes(q);
      const matchProv = (b.providerName || '').toLowerCase().includes(q);
      const matchId = (b.bookingId || b.id || '').toLowerCase().includes(q);
      const matchServ = (b.serviceTitle || '').toLowerCase().includes(q);
      if (!matchCust && !matchProv && !matchId && !matchServ) return false;
    }
    return true;
  });

  const escrowHeldTotal = bookings
    .filter((b) => b.escrowStatus === 'Held in Escrow' || b.escrowStatus === 'held')
    .reduce((sum, b) => sum + (Number(b.totalAmount ?? b.amount) || 0), 0);

  return (
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Top Banner Stats */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Escrow Protected Custody</span>
          <span className="text-2xl font-black text-[#1B4D3E] mt-1 block">
            LKR {escrowHeldTotal.toLocaleString()}
          </span>
          <span className="text-xs text-emerald-600 font-medium">Funds held until service completion</span>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Active Jobs Live</span>
          <span className="text-2xl font-black text-teal-700 mt-1 block">
            {bookings.filter((b) => b.bookingStatus === 'In Progress' || b.bookingStatus === 'Confirmed').length} Jobs
          </span>
          <span className="text-xs text-slate-400">GPS & Check-in active</span>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Smart Auto-Reassignment</span>
          <span className="text-2xl font-black text-blue-700 mt-1 block">Standby Enabled</span>
          <span className="text-xs text-slate-400">Immediate backup provider matching</span>
        </div>
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-slate-200 pb-3">
        <div className="flex items-center space-x-2 overflow-x-auto">
          {['All', 'Held', 'Released', 'Disputed'].map((status) => (
            <button
              key={status}
              onClick={() => setFilterStatus(status)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition ${
                filterStatus === status ? 'bg-[#2D6A4F] text-white shadow-xs' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
              }`}
            >
              {status === 'Held' ? 'Funds Held in Escrow' : status}
            </button>
          ))}
        </div>

        <div className="relative">
          <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search booking ID, customer, provider..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Bookings & Escrow Table */}
      <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
              <tr>
                <th className="py-3.5 px-4">Booking ID & Type</th>
                <th className="py-3.5 px-4">Service & Location</th>
                <th className="py-3.5 px-4">Customer</th>
                <th className="py-3.5 px-4">Assigned Provider</th>
                <th className="py-3.5 px-4">Escrow Fund Amount</th>
                <th className="py-3.5 px-4">Service Lifecycle</th>
                <th className="py-3.5 px-4 text-right">Escrow Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {filteredBookings.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-slate-400">
                    No bookings match the current filter.
                  </td>
                </tr>
              ) : filteredBookings.map((b) => {
                const amountVal = Number(b.totalAmount ?? b.amount) || 0;
                const displayId = b.bookingId || b.id;
                const displayType = b.type || b.category || 'General';
                const displayDate = b.dateTime || `${b.scheduledDate || ''} • ${b.scheduledTime || ''}`;
                const displayStatus = b.bookingStatus || b.status || 'Requested';
                return (
                <tr key={b.id} className="hover:bg-slate-50/70 transition">
                  <td className="py-3.5 px-4">
                    <span className="font-bold text-slate-800 font-mono block">{displayId}</span>
                    <span className="text-[10px] px-1.5 py-0.2 rounded bg-slate-100 text-slate-600 font-medium">
                      {displayType}
                    </span>
                  </td>

                  <td className="py-3.5 px-4">
                    <span className="font-bold text-slate-800 block">{b.serviceTitle}</span>
                    <span className="text-[11px] text-slate-400">{b.location} • {displayDate}</span>
                  </td>

                  <td className="py-3.5 px-4">
                    <span className="font-semibold text-slate-800 block">{b.customerName}</span>
                    <span className="text-[11px] text-slate-400">{b.customerPhone}</span>
                  </td>

                  <td className="py-3.5 px-4">
                    <span className="font-semibold text-slate-800 block">{b.providerName}</span>
                    <div className="flex items-center space-x-1.5 mt-0.5">
                      <span className="text-[11px] text-slate-400">{b.providerPhone || '—'}</span>
                      {b.providerCheckedIn && (
                        <span className="text-[9px] px-1 py-0.2 rounded bg-emerald-100 text-emerald-800 font-bold">
                          Checked-In
                        </span>
                      )}
                    </div>
                  </td>

                  <td className="py-3.5 px-4">
                    <span className="font-black text-sm text-[#1B4D3E] block">
                      LKR {amountVal.toLocaleString()}
                    </span>
                    <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold inline-block mt-0.5 ${
                      b.escrowStatus === 'Held in Escrow' ? 'bg-amber-100 text-amber-800 border border-amber-300' :
                      b.escrowStatus === 'Released to Provider' ? 'bg-emerald-100 text-emerald-800 border border-emerald-300' :
                      'bg-rose-100 text-rose-800 border border-rose-300'
                    }`}>
                      {b.escrowStatus}
                    </span>
                  </td>

                  <td className="py-3.5 px-4">
                    <span className="font-bold text-slate-700 block">{displayStatus}</span>
                    {b.warrantyEligible && (
                      <span className="text-[10px] text-emerald-700 bg-emerald-50 px-1 py-0.2 rounded font-medium">
                        ✓ {b.warrantyMonths}m Warranty
                      </span>
                    )}
                  </td>

                  <td className="py-3.5 px-4 text-right">
                    <div className="flex items-center justify-end space-x-1.5">
                      {b.escrowStatus === 'Held in Escrow' && (
                        <button
                          onClick={() => {
                            if (confirm(`Release LKR ${amountVal.toLocaleString()} from escrow to provider ${b.providerName}?`)) {
                              onReleaseEscrow(b.id);
                            }
                          }}
                          className="px-2.5 py-1 bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg text-xs font-bold transition shadow-xs"
                        >
                          Release Escrow
                        </button>
                      )}

                      {b.escrowStatus === 'Disputed' && (
                        <>
                          <button
                            onClick={() => onRefundCustomer(b.id)}
                            className="px-2 py-1 bg-rose-600 hover:bg-rose-700 text-white rounded-lg text-xs font-bold transition"
                          >
                            Refund
                          </button>
                          <button
                            onClick={() => onReleaseEscrow(b.id)}
                            className="px-2 py-1 bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg text-xs font-bold transition"
                          >
                            Release
                          </button>
                        </>
                      )}

                      {displayStatus === 'Confirmed' && (
                        <button
                          onClick={() => onAutoReassign(b.id)}
                          title="Trigger Smart Auto-Reassignment if provider delayed"
                          className="p-1 text-blue-600 hover:bg-blue-50 rounded-lg transition"
                        >
                          <RefreshCw className="w-3.5 h-3.5" />
                        </button>
                      )}
                    </div>
                  </td>
                </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

