import React, { useState } from 'react';
import {
  Users,
  Search,
  MapPin,
  Phone,
  Mail,
  ShieldAlert,
  Calendar,
  CreditCard,
  Ban,
  CheckCircle,
  XCircle,
  Edit2,
  Clock,
  AlertCircle
} from 'lucide-react';

export default function CustomersView({
  customers,
  onApproveCustomer,
  onRejectCustomer,
  onToggleStatus,
  onEditCustomer,
}) {
  const [activeFilter, setActiveFilter] = useState('all'); // 'all', 'pending', 'active', 'suspended'
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedCity, setSelectedCity] = useState('All');

  const filteredCustomers = customers.filter((cust) => {
    // Filter by approval/account status
    if (activeFilter === 'pending' && cust.approvalStatus !== 'pending') return false;
    if (activeFilter === 'active' && cust.status !== 'Active') return false;
    if (activeFilter === 'suspended' && cust.status !== 'Suspended') return false;

    // City
    if (selectedCity !== 'All' && !cust.city.toLowerCase().includes(selectedCity.toLowerCase())) return false;

    // Search
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchName = cust.name.toLowerCase().includes(q);
      const matchPhone = cust.phone.includes(q);
      const matchEmail = cust.email.toLowerCase().includes(q);
      if (!matchName && !matchPhone && !matchEmail) return false;
    }
    return true;
  });

  const pendingCount = customers.filter((c) => c.approvalStatus === 'pending').length;
  const activeCount = customers.filter((c) => c.status === 'Active').length;
  const suspendedCount = customers.filter((c) => c.status === 'Suspended').length;

  return (
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Top Banner / Metrics */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Active Households</span>
            <span className="text-2xl font-black text-[#1A3C5E] mt-1 block">{activeCount} Approved</span>
            <span className="text-xs text-slate-400">Total registered: {customers.length}</span>
          </div>
          <div className="p-3 bg-emerald-50 text-emerald-600 rounded-2xl border border-emerald-200">
            <CheckCircle className="w-6 h-6" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Pending Registrations</span>
            <span className="text-2xl font-black text-amber-600 mt-1 block">{pendingCount} Awaiting Review</span>
            <span className="text-xs text-slate-400">Needs Admin Approval</span>
          </div>
          <div className="p-3 bg-amber-50 text-amber-600 rounded-2xl border border-amber-200">
            <Clock className="w-6 h-6" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Suspended Accounts</span>
            <span className="text-2xl font-black text-rose-600 mt-1 block">{suspendedCount} Suspended</span>
            <span className="text-xs text-slate-400">Restricted access</span>
          </div>
          <div className="p-3 bg-rose-50 text-rose-600 rounded-2xl border border-rose-200">
            <Ban className="w-6 h-6" />
          </div>
        </div>
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-slate-200 pb-3">
        <div className="flex items-center space-x-2 overflow-x-auto">
          {[
            { id: 'all', label: `All (${customers.length})` },
            { id: 'pending', label: `Pending Approval (${pendingCount})` },
            { id: 'active', label: `Active (${activeCount})` },
            { id: 'suspended', label: `Suspended (${suspendedCount})` },
          ].map((tab) => (
            <button
              key={tab.id}
              onClick={() => setActiveFilter(tab.id)}
              className={`px-3 py-1.5 rounded-xl text-xs font-bold transition whitespace-nowrap ${
                activeFilter === tab.id
                  ? 'bg-[#1A3C5E] text-white shadow-xs'
                  : 'bg-white text-slate-600 hover:bg-slate-100 border border-slate-200'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>

        <div className="flex items-center space-x-2">
          <select
            value={selectedCity}
            onChange={(e) => setSelectedCity(e.target.value)}
            className="px-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 focus:outline-none"
          >
            <option value="All">All Cities (Sri Lanka)</option>
            <option value="Colombo">Colombo</option>
            <option value="Kurunegala">Kurunegala</option>
            <option value="Kandy">Kandy</option>
          </select>

          <div className="relative">
            <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
            <input
              type="text"
              placeholder="Search customer name, phone..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
            />
          </div>
        </div>
      </div>

      {/* Customers Table */}
      <div className="bg-white rounded-2xl border border-slate-200/90 shadow-xs overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs">
            <thead className="bg-slate-50 text-slate-500 font-semibold border-b border-slate-200">
              <tr>
                <th className="py-3.5 px-4">Customer</th>
                <th className="py-3.5 px-4">Contact & Location</th>
                <th className="py-3.5 px-4">Emergency Contact (SOS)</th>
                <th className="py-3.5 px-4">Bookings & Spending</th>
                <th className="py-3.5 px-4">Registration Status</th>
                <th className="py-3.5 px-4 text-right">Admin Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {filteredCustomers.length === 0 ? (
                <tr>
                  <td colSpan={6} className="py-12 text-center text-slate-400">
                    No customers match the current filter.
                  </td>
                </tr>
              ) : (
                filteredCustomers.map((cust) => (
                  <tr key={cust.id} className="hover:bg-slate-50/70 transition">
                    <td className="py-3.5 px-4">
                      <div className="flex items-center space-x-3">
                        <img
                          src={cust.avatar || `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(cust.name || 'C')}`}
                          alt={cust.name}
                          onError={(e) => {
                            e.currentTarget.onerror = null;
                            e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(cust.name || 'C')}`;
                          }}
                          className="w-10 h-10 rounded-full object-cover ring-1 ring-slate-200"
                        />
                        <div>
                          <span className="font-bold text-slate-800 block text-xs">{cust.name}</span>
                          <span className="text-[11px] text-slate-400 font-mono">ID: {cust.customerId || cust.id}</span>
                        </div>
                      </div>
                    </td>

                    <td className="py-3.5 px-4">
                      <div className="flex items-center space-x-1.5 text-slate-700">
                        <Phone className="w-3.5 h-3.5 text-slate-400" />
                        <span>{cust.phone}</span>
                      </div>
                      <div className="flex items-center space-x-1.5 text-slate-500 mt-0.5">
                        <MapPin className="w-3.5 h-3.5 text-slate-400" />
                        <span>{cust.address}</span>
                      </div>
                    </td>

                    <td className="py-3.5 px-4">
                      <div className="flex items-center space-x-1.5 text-[#1B4D3E] font-medium bg-emerald-50 px-2 py-1 rounded-lg border border-emerald-200 inline-block">
                        <ShieldAlert className="w-3.5 h-3.5 text-emerald-700 inline mr-1" />
                        <span>{cust.emergencyContact || 'Configured via App'}</span>
                      </div>
                    </td>

                    <td className="py-3.5 px-4">
                      <span className="font-bold text-slate-800 block">{cust.totalBookings || 0} Completed</span>
                      <span className="font-bold text-[#1B4D3E] text-xs">
                        LKR {(cust.totalSpent || 0).toLocaleString()}
                      </span>
                    </td>

                    <td className="py-3.5 px-4">
                      <span className={`px-2.5 py-1 rounded-full text-[10px] font-bold ${
                        cust.approvalStatus === 'pending'
                          ? 'bg-amber-100 text-amber-800'
                          : cust.status === 'Active'
                          ? 'bg-emerald-100 text-emerald-800'
                          : 'bg-rose-100 text-rose-800'
                      }`}>
                        {cust.approvalStatus === 'pending' ? 'Pending Approval' : cust.status}
                      </span>
                    </td>

                    <td className="py-3.5 px-4 text-right">
                      <div className="flex items-center justify-end space-x-1.5">
                        {cust.approvalStatus === 'pending' ? (
                          <>
                            <button
                              onClick={() => onApproveCustomer && onApproveCustomer(cust.id)}
                              className="px-2.5 py-1 bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg text-xs font-bold transition flex items-center space-x-1"
                              title="Approve Customer Registration"
                            >
                              <CheckCircle className="w-3 h-3" />
                              <span>Approve</span>
                            </button>
                            <button
                              onClick={() => onRejectCustomer && onRejectCustomer(cust.id)}
                              className="px-2.5 py-1 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-lg text-xs font-bold transition flex items-center space-x-1"
                              title="Reject Registration"
                            >
                              <XCircle className="w-3 h-3" />
                              <span>Reject</span>
                            </button>
                          </>
                        ) : (
                          <button
                            onClick={() => onToggleStatus && onToggleStatus(cust.id)}
                            className={`px-3 py-1 rounded-lg text-xs font-bold transition ${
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
                          className="p-1.5 text-slate-500 hover:text-slate-800 hover:bg-slate-100 rounded-lg border border-slate-200 transition"
                          title="Edit Customer Details"
                        >
                          <Edit2 className="w-3.5 h-3.5" />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
