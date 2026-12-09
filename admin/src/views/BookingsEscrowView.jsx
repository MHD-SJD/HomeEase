import React, { useState } from 'react';
import {
  CalendarCheck,
  CheckCircle2,
  Clock,
  Search,
  RefreshCw,
} from 'lucide-react';

export default function BookingsEscrowView({
  bookings = [],
  onAutoReassign,
}) {
  const [filterStatus, setFilterStatus] = useState('All');
  const [searchQuery, setSearchQuery] = useState('');

  const getStatus = (b) => b.bookingStatus || b.status || 'Requested';

  const filteredBookings = bookings.filter((b) => {
    const st = getStatus(b);
    if (filterStatus !== 'All' && st.toLowerCase() !== filterStatus.toLowerCase()) {
      return false;
    }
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

  const activeCount = bookings.filter((b) => {
    const st = getStatus(b);
    return st === 'Confirmed' || st === 'In Progress';
  }).length;

  const completedCount = bookings.filter((b) => getStatus(b) === 'Completed').length;

  const statusBadgeClass = (st) => {
    switch (st) {
      case 'Completed':
        return 'bg-emerald-100 text-emerald-800 border-emerald-200';
      case 'Confirmed':
      case 'In Progress':
        return 'bg-blue-100 text-blue-800 border-blue-200';
      case 'Cancelled':
      case 'Declined':
        return 'bg-rose-100 text-rose-800 border-rose-200';
      default:
        return 'bg-amber-100 text-amber-800 border-amber-200';
    }
  };

  return (
    <div className="p-6 lg:p-8 space-y-6 max-w-7xl mx-auto">
      {/* Clean 3-Card Summary */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Total Bookings
            </span>
            <span className="text-2xl font-black text-[#1B4D3E] mt-1 block">
              {bookings.length}
            </span>
          </div>
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700">
            <CalendarCheck className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Active &amp; Upcoming
            </span>
            <span className="text-2xl font-black text-blue-700 mt-1 block">
              {activeCount}
            </span>
          </div>
          <div className="p-3 rounded-xl bg-blue-50 text-blue-700">
            <Clock className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Completed Jobs
            </span>
            <span className="text-2xl font-black text-emerald-700 mt-1 block">
              {completedCount}
            </span>
          </div>
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700">
            <CheckCircle2 className="w-5 h-5" />
          </div>
        </div>
      </div>

      {/* Filter Pills & Search */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-center space-x-2 overflow-x-auto pb-1">
          {['All', 'Requested', 'Confirmed', 'In Progress', 'Completed', 'Cancelled'].map((status) => (
            <button
              key={status}
              onClick={() => setFilterStatus(status)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition whitespace-nowrap cursor-pointer ${
                filterStatus === status
                  ? 'bg-[#2D6A4F] text-white shadow-xs'
                  : 'bg-white border border-slate-200 text-slate-600 hover:bg-slate-50'
              }`}
            >
              {status}
            </button>
          ))}
        </div>

        <div className="relative">
          <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search booking, customer, provider..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full sm:w-64 pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Clean Bookings Table */}
      <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
              <tr>
                <th className="py-3.5 px-4">Booking</th>
                <th className="py-3.5 px-4">Service &amp; Schedule</th>
                <th className="py-3.5 px-4">Customer</th>
                <th className="py-3.5 px-4">Service Provider</th>
                <th className="py-3.5 px-4">Amount</th>
                <th className="py-3.5 px-4">Status</th>
                {onAutoReassign && <th className="py-3.5 px-4 text-right">Action</th>}
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {filteredBookings.length === 0 ? (
                <tr>
                  <td colSpan={onAutoReassign ? 7 : 6} className="py-12 text-center text-slate-400">
                    No bookings found.
                  </td>
                </tr>
              ) : (
                filteredBookings.map((b) => {
                  const amountVal = Number(b.totalAmount ?? b.amount) || 0;
                  const displayId = b.bookingId || b.id;
                  const displayType = b.type || b.category || 'General';
                  const displayDate = b.dateTime || `${b.scheduledDate || ''} • ${b.scheduledTime || ''}`;
                  const displayStatus = getStatus(b);

                  return (
                    <tr key={b.id} className="hover:bg-slate-50/70 transition">
                      <td className="py-3.5 px-4">
                        <span className="font-bold text-slate-800 font-mono block">{displayId}</span>
                        <span className="text-[10px] px-1.5 py-0.5 rounded bg-slate-100 text-slate-600 font-medium">
                          {displayType}
                        </span>
                      </td>

                      <td className="py-3.5 px-4">
                        <span className="font-bold text-slate-800 block">{b.serviceTitle}</span>
                        <span className="text-[11px] text-slate-400">
                          {b.location ? `${b.location} • ` : ''}
                          {displayDate}
                        </span>
                      </td>

                      <td className="py-3.5 px-4">
                        <span className="font-semibold text-slate-800 block">{b.customerName}</span>
                        <span className="text-[11px] text-slate-400">{b.customerPhone || '—'}</span>
                      </td>

                      <td className="py-3.5 px-4">
                        <span className="font-semibold text-slate-800 block">{b.providerName}</span>
                        <span className="text-[11px] text-slate-400">{b.providerPhone || '—'}</span>
                      </td>

                      <td className="py-3.5 px-4">
                        <span className="font-bold text-sm text-[#1B4D3E]">
                          LKR {amountVal.toLocaleString()}
                        </span>
                      </td>

                      <td className="py-3.5 px-4">
                        <span
                          className={`px-2.5 py-1 rounded-full text-[10.5px] font-bold border inline-block ${statusBadgeClass(
                            displayStatus
                          )}`}
                        >
                          {displayStatus}
                        </span>
                      </td>

                      {onAutoReassign && (
                        <td className="py-3.5 px-4 text-right">
                          {displayStatus === 'Confirmed' ? (
                            <button
                              onClick={() => onAutoReassign(b.id)}
                              title="Reassign provider"
                              className="p-1.5 text-blue-600 hover:bg-blue-50 rounded-lg transition cursor-pointer"
                            >
                              <RefreshCw className="w-3.5 h-3.5" />
                            </button>
                          ) : (
                            <span className="text-slate-300">—</span>
                          )}
                        </td>
                      )}
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
