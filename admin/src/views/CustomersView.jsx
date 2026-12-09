import React, { useState } from 'react';
import {
  Search,
  MapPin,
  Phone,
  Mail,
  ShieldAlert,
  Ban,
  CheckCircle,
  XCircle,
  Edit2,
  Clock,
  ChevronDown,
  ChevronUp,
} from 'lucide-react';

export default function CustomersView({
  customers = [],
  onApproveCustomer,
  onRejectCustomer,
  onToggleStatus,
  onEditCustomer,
}) {
  const [activeFilter, setActiveFilter] = useState('all');
  const [searchQuery, setSearchQuery] = useState('');
  const [expandedIds, setExpandedIds] = useState({});

  const toggleExpand = (id) => {
    setExpandedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const filteredCustomers = customers.filter((cust) => {
    if (activeFilter === 'pending' && cust.approvalStatus !== 'pending') return false;
    if (activeFilter === 'active' && cust.status !== 'Active') return false;
    if (activeFilter === 'suspended' && cust.status !== 'Suspended') return false;

    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchName = (cust.name || '').toLowerCase().includes(q);
      const matchPhone = (cust.phone || '').includes(q);
      const matchEmail = (cust.email || '').toLowerCase().includes(q);
      const matchCity = (cust.city || '').toLowerCase().includes(q);
      if (!matchName && !matchPhone && !matchEmail && !matchCity) return false;
    }
    return true;
  });

  const pendingCount = customers.filter((c) => c.approvalStatus === 'pending').length;
  const activeCount = customers.filter((c) => c.status === 'Active').length;
  const suspendedCount = customers.filter((c) => c.status === 'Suspended').length;

  return (
    <div className="p-6 lg:p-8 space-y-6 max-w-7xl mx-auto">
      {/* Clean 3-Card Summary */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Active Customers
            </span>
            <span className="text-2xl font-black text-[#1B4D3E] mt-1 block">{activeCount}</span>
          </div>
          <div className="p-3 bg-emerald-50 text-emerald-600 rounded-xl">
            <CheckCircle className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Pending Approval
            </span>
            <span className="text-2xl font-black text-amber-600 mt-1 block">{pendingCount}</span>
          </div>
          <div className="p-3 bg-amber-50 text-amber-600 rounded-xl">
            <Clock className="w-5 h-5" />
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
            <Ban className="w-5 h-5" />
          </div>
        </div>
      </div>

      {/* Filter Pills & Search */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-center space-x-2 overflow-x-auto pb-1">
          {[
            { id: 'all', label: `All (${customers.length})` },
            { id: 'pending', label: `Pending (${pendingCount})` },
            { id: 'active', label: `Active (${activeCount})` },
            { id: 'suspended', label: `Suspended (${suspendedCount})` },
          ].map((tab) => (
            <button
              key={tab.id}
              onClick={() => setActiveFilter(tab.id)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition whitespace-nowrap cursor-pointer ${
                activeFilter === tab.id
                  ? 'bg-[#2D6A4F] text-white shadow-xs'
                  : 'bg-white text-slate-600 hover:bg-slate-50 border border-slate-200'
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
            placeholder="Search name, phone, city..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full sm:w-64 pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Clean Customers List with View More */}
      <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
              <tr>
                <th className="py-3.5 px-4">Customer</th>
                <th className="py-3.5 px-4">City</th>
                <th className="py-3.5 px-4">Status</th>
                <th className="py-3.5 px-4 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {filteredCustomers.length === 0 ? (
                <tr>
                  <td colSpan={4} className="py-12 text-center text-slate-400">
                    No customers found.
                  </td>
                </tr>
              ) : (
                filteredCustomers.map((cust) => {
                  const isExpanded = !!expandedIds[cust.id];
                  return (
                    <React.Fragment key={cust.id}>
                      <tr className="hover:bg-slate-50/70 transition">
                        <td className="py-3.5 px-4">
                          <div className="flex items-center space-x-3">
                            <img
                              src={
                                cust.avatar ||
                                `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                                  cust.name || 'C'
                                )}`
                              }
                              alt={cust.name}
                              onError={(e) => {
                                e.currentTarget.onerror = null;
                                e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                                  cust.name || 'C'
                                )}`;
                              }}
                              className="w-10 h-10 rounded-full object-cover ring-1 ring-slate-200 shrink-0"
                            />
                            <div>
                              <span className="font-bold text-slate-800 block text-xs">
                                {cust.name}
                              </span>
                              <span className="text-[11px] text-slate-500 flex items-center gap-1 mt-0.5">
                                <Phone className="w-3 h-3 text-slate-400" />
                                {cust.phone || '—'}
                              </span>
                            </div>
                          </div>
                        </td>

                        <td className="py-3.5 px-4 text-slate-600 font-medium">
                          {cust.city || '—'}
                        </td>

                        <td className="py-3.5 px-4">
                          <span
                            className={`px-2.5 py-1 rounded-full text-[10.5px] font-bold ${
                              cust.approvalStatus === 'pending'
                                ? 'bg-amber-100 text-amber-800'
                                : cust.status === 'Active'
                                ? 'bg-emerald-100 text-emerald-800'
                                : 'bg-rose-100 text-rose-800'
                            }`}
                          >
                            {cust.approvalStatus === 'pending' ? 'Pending' : cust.status}
                          </span>
                        </td>

                        <td className="py-3.5 px-4 text-right">
                          <div className="flex items-center justify-end space-x-1.5">
                            <button
                              onClick={() => toggleExpand(cust.id)}
                              className="px-2.5 py-1 bg-emerald-50 hover:bg-emerald-100 text-[#2D6A4F] rounded-lg text-[11px] font-bold transition inline-flex items-center gap-1 cursor-pointer"
                            >
                              <span>{isExpanded ? 'Show Less' : 'View More'}</span>
                              {isExpanded ? (
                                <ChevronUp className="w-3.5 h-3.5" />
                              ) : (
                                <ChevronDown className="w-3.5 h-3.5" />
                              )}
                            </button>

                            {cust.approvalStatus === 'pending' ? (
                              <>
                                <button
                                  onClick={() => onApproveCustomer && onApproveCustomer(cust.id)}
                                  className="px-2.5 py-1 bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg text-[11px] font-bold transition inline-flex items-center gap-1 cursor-pointer"
                                >
                                  <CheckCircle className="w-3 h-3" />
                                  <span>Approve</span>
                                </button>
                                <button
                                  onClick={() => onRejectCustomer && onRejectCustomer(cust.id)}
                                  className="px-2.5 py-1 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-lg text-[11px] font-bold transition inline-flex items-center gap-1 cursor-pointer"
                                >
                                  <XCircle className="w-3 h-3" />
                                  <span>Reject</span>
                                </button>
                              </>
                            ) : (
                              <button
                                onClick={() => onToggleStatus && onToggleStatus(cust.id)}
                                className={`px-2.5 py-1 rounded-lg text-[11px] font-bold transition cursor-pointer ${
                                  cust.status === 'Active'
                                    ? 'bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200'
                                    : 'bg-emerald-50 hover:bg-emerald-100 text-emerald-700 border border-emerald-200'
                                }`}
                              >
                                {cust.status === 'Active' ? 'Suspend' : 'Activate'}
                              </button>
                            )}

                            <button
                              onClick={() => onEditCustomer && onEditCustomer(cust)}
                              className="p-1.5 text-slate-500 hover:text-slate-800 hover:bg-slate-100 rounded-lg border border-slate-200 transition cursor-pointer"
                              title="Edit Customer"
                            >
                              <Edit2 className="w-3.5 h-3.5" />
                            </button>
                          </div>
                        </td>
                      </tr>

                      {isExpanded && (
                        <tr className="bg-slate-50/80">
                          <td colSpan={4} className="px-6 py-4">
                            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 text-xs">
                              <div>
                                <span className="text-[10px] font-bold uppercase text-slate-400 block">
                                  Email &amp; ID
                                </span>
                                <span className="text-slate-800 font-semibold flex items-center gap-1 mt-1">
                                  <Mail className="w-3.5 h-3.5 text-slate-400" />
                                  {cust.email || '—'}
                                </span>
                                <span className="text-[11px] text-slate-400 font-mono block mt-0.5">
                                  ID: {cust.customerId || cust.id}
                                </span>
                              </div>

                              <div>
                                <span className="text-[10px] font-bold uppercase text-slate-400 block">
                                  Address
                                </span>
                                <span className="text-slate-700 font-medium flex items-start gap-1 mt-1">
                                  <MapPin className="w-3.5 h-3.5 text-slate-400 shrink-0 mt-0.5" />
                                  <span>{cust.address || '—'}</span>
                                </span>
                              </div>

                              <div>
                                <span className="text-[10px] font-bold uppercase text-slate-400 block">
                                  Emergency Contact
                                </span>
                                <span className="text-[#1B4D3E] font-semibold flex items-center gap-1 mt-1">
                                  <ShieldAlert className="w-3.5 h-3.5 text-emerald-600" />
                                  {cust.emergencyContact || 'Not set'}
                                </span>
                              </div>

                              <div>
                                <span className="text-[10px] font-bold uppercase text-slate-400 block">
                                  Activity
                                </span>
                                <span className="text-slate-800 font-bold block mt-1">
                                  {cust.totalBookings || 0} Bookings • LKR{' '}
                                  {(cust.totalSpent || 0).toLocaleString()}
                                </span>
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
    </div>
  );
}
