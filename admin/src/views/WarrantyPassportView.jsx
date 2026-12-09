import React, { useState } from 'react';
import {
  Award,
  Search,
  QrCode,
  CheckCircle,
  ChevronDown,
  ChevronUp,
} from 'lucide-react';

export default function WarrantyPassportView({ warranties = [] }) {
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState('All');
  const [expandedIds, setExpandedIds] = useState({});

  const toggleExpand = (id) => {
    setExpandedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const filtered = warranties.filter((w) => {
    if (statusFilter === 'Active' && w.status !== 'Active') return false;
    if (statusFilter === 'Expired' && w.status === 'Active') return false;
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchCust = (w.customerName || '').toLowerCase().includes(q);
      const matchProv = (w.providerName || '').toLowerCase().includes(q);
      const matchTitle = (w.serviceTitle || '').toLowerCase().includes(q);
      const matchId = (w.id || '').toLowerCase().includes(q);
      if (!matchCust && !matchProv && !matchTitle && !matchId) return false;
    }
    return true;
  });

  const activeCount = warranties.filter((w) => w.status === 'Active').length;

  return (
    <div className="p-6 lg:p-8 space-y-6 max-w-7xl mx-auto">
      {/* Clean 2-Card Summary */}
      <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Total Warranties
            </span>
            <span className="text-2xl font-black text-[#1B4D3E] mt-1 block">
              {warranties.length}
            </span>
          </div>
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700">
            <Award className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Active Coverage
            </span>
            <span className="text-2xl font-black text-emerald-700 mt-1 block">
              {activeCount} Active
            </span>
          </div>
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700">
            <CheckCircle className="w-5 h-5" />
          </div>
        </div>
      </div>

      {/* Filter Pills & Search */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-center space-x-2">
          {['All', 'Active', 'Expired'].map((tab) => (
            <button
              key={tab}
              onClick={() => setStatusFilter(tab)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition cursor-pointer ${
                statusFilter === tab
                  ? 'bg-[#2D6A4F] text-white shadow-xs'
                  : 'bg-white border border-slate-200 text-slate-600 hover:bg-slate-50'
              }`}
            >
              {tab}
            </button>
          ))}
        </div>

        <div className="relative">
          <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search warranty, customer, provider..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full sm:w-64 pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Clean Warranties Grid with View More */}
      {filtered.length === 0 ? (
        <div className="p-12 text-center bg-white rounded-2xl border border-slate-200 text-xs text-slate-400">
          No digital warranties found.
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {filtered.map((w) => {
            const isExpanded = !!expandedIds[w.id];
            return (
              <div
                key={w.id}
                className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition flex flex-col justify-between space-y-3"
              >
                <div>
                  {/* Compact Header */}
                  <div className="flex items-center justify-between gap-2 mb-2.5">
                    <span className="font-mono text-xs font-bold text-slate-600 bg-slate-100 px-2 py-0.5 rounded">
                      {w.id}
                    </span>
                    <span
                      className={`px-2.5 py-0.5 rounded-full text-[10px] font-bold ${
                        w.status === 'Active'
                          ? 'bg-emerald-100 text-emerald-800'
                          : 'bg-slate-100 text-slate-600'
                      }`}
                    >
                      {w.status}
                    </span>
                  </div>

                  <h4 className="font-bold text-[#1A3C5E] text-sm mb-2">
                    {w.serviceTitle}
                  </h4>

                  {/* Essential 2-Line Summary */}
                  <div className="space-y-1 text-xs text-slate-600 bg-slate-50 px-3 py-2.5 rounded-xl border border-slate-100">
                    <div className="flex justify-between">
                      <span className="text-slate-400">Customer</span>
                      <span className="font-semibold text-slate-800">{w.customerName}</span>
                    </div>
                    <div className="flex justify-between">
                      <span className="text-slate-400">Expires</span>
                      <span className="font-bold text-[#1B4D3E]">{w.expiryDate}</span>
                    </div>
                  </div>

                  {/* Expandable Details */}
                  {isExpanded && (
                    <div className="mt-3 space-y-2.5 text-xs border-t border-slate-100 pt-3">
                      <div className="flex justify-between">
                        <span className="text-slate-400">Provider</span>
                        <span className="font-semibold text-slate-800">{w.providerName}</span>
                      </div>
                      <div className="flex justify-between">
                        <span className="text-slate-400">Issued Date</span>
                        <span className="text-slate-600">{w.issuedDate}</span>
                      </div>
                      {w.partsReplaced && (
                        <div className="p-2.5 bg-slate-50 rounded-xl border border-slate-100">
                          <span className="text-[10px] font-bold uppercase text-slate-400 block">
                            Parts / Work Covered
                          </span>
                          <span className="text-slate-700 font-medium block mt-0.5">
                            {w.partsReplaced}
                          </span>
                        </div>
                      )}
                      {w.qrCodeString && (
                        <div className="flex items-center justify-between text-[11px] text-emerald-700 bg-emerald-50 px-2.5 py-1.5 rounded-lg">
                          <span className="flex items-center gap-1 font-bold">
                            <QrCode className="w-3.5 h-3.5" /> QR Code
                          </span>
                          <span className="font-mono text-[10px] truncate max-w-[140px]">
                            {w.qrCodeString}
                          </span>
                        </div>
                      )}
                    </div>
                  )}
                </div>

                {/* View More Button */}
                <button
                  onClick={() => toggleExpand(w.id)}
                  className="w-full py-1.5 bg-emerald-50 hover:bg-emerald-100 text-[#2D6A4F] rounded-xl text-[11px] font-bold transition inline-flex items-center justify-center gap-1 cursor-pointer"
                >
                  <span>{isExpanded ? 'Show Less' : 'View More'}</span>
                  {isExpanded ? (
                    <ChevronUp className="w-3.5 h-3.5" />
                  ) : (
                    <ChevronDown className="w-3.5 h-3.5" />
                  )}
                </button>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
