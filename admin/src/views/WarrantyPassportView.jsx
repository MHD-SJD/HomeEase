import React, { useState } from 'react';
import {
  Award,
  ShieldCheck,
  Search,
  QrCode,
  Calendar,
  Wrench,
  CheckCircle,
  Clock,
  User,
  ExternalLink
} from 'lucide-react';

export default function WarrantyPassportView({ warranties }) {
  const [searchQuery, setSearchQuery] = useState('');

  const filtered = warranties.filter((w) => {
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchCust = w.customerName.toLowerCase().includes(q);
      const matchProv = w.providerName.toLowerCase().includes(q);
      const matchTitle = w.serviceTitle.toLowerCase().includes(q);
      const matchId = w.id.toLowerCase().includes(q);
      if (!matchCust && !matchProv && !matchTitle && !matchId) return false;
    }
    return true;
  });

  return (
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Top Banner */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Digital Passports Issued</span>
          <span className="text-2xl font-black text-[#1A3C5E] mt-1 block">{warranties.length} Records</span>
          <span className="text-xs text-slate-400">Cryptographically verifiable</span>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Active Warranties</span>
          <span className="text-2xl font-black text-emerald-700 mt-1 block">
            {warranties.filter((w) => w.status === 'Active').length} Active
          </span>
          <span className="text-xs text-emerald-600 font-medium">Under free repair coverage</span>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">QR Code Verification</span>
          <span className="text-2xl font-black text-teal-700 mt-1 block">100% Tamper Proof</span>
          <span className="text-xs text-slate-400">Integrated home service history</span>
        </div>
      </div>

      {/* Search Bar */}
      <div className="flex items-center justify-between border-b border-slate-200 pb-3">
        <div className="text-xs text-slate-500 font-medium">
          Showing digital home maintenance passports and repair warranties
        </div>
        <div className="relative">
          <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search warranty ID, parts, customer..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Warranties Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
        {filtered.map((w) => (
          <div
            key={w.id}
            className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition flex flex-col justify-between"
          >
            <div>
              {/* Header */}
              <div className="flex items-start justify-between gap-2 mb-3">
                <div className="flex items-center space-x-2">
                  <div className="p-1.5 bg-emerald-50 rounded-lg text-emerald-700 border border-emerald-200">
                    <Award className="w-4 h-4" />
                  </div>
                  <div>
                    <span className="font-mono text-xs font-bold text-slate-800">{w.id}</span>
                    <span className="text-[10px] text-slate-400 block">Service: {w.serviceId}</span>
                  </div>
                </div>

                <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold ${
                  w.status === 'Active' ? 'bg-emerald-100 text-emerald-800' : 'bg-slate-100 text-slate-600'
                }`}>
                  {w.status}
                </span>
              </div>

              <h4 className="font-bold text-[#1A3C5E] text-sm mb-2">{w.serviceTitle}</h4>

              {/* Parts replaced */}
              <div className="p-3 bg-slate-50 rounded-xl border border-slate-100 mb-3 text-xs space-y-1">
                <span className="text-slate-400 font-semibold block text-[11px] uppercase">Parts Replaced</span>
                <span className="font-medium text-slate-800">{w.partsReplaced}</span>
              </div>

              {/* Customer and Provider */}
              <div className="space-y-1 text-xs text-slate-500 mb-4">
                <div className="flex justify-between">
                  <span>Customer:</span>
                  <span className="font-semibold text-slate-800">{w.customerName}</span>
                </div>
                <div className="flex justify-between">
                  <span>Provider:</span>
                  <span className="font-semibold text-slate-800">{w.providerName}</span>
                </div>
                <div className="flex justify-between">
                  <span>Issued Date:</span>
                  <span className="text-slate-600">{w.issuedDate}</span>
                </div>
                <div className="flex justify-between">
                  <span>Expires:</span>
                  <span className="font-bold text-[#1B4D3E]">{w.expiryDate}</span>
                </div>
              </div>
            </div>

            {/* QR Verification String */}
            <div className="pt-3 border-t border-slate-100 flex items-center justify-between">
              <div className="flex items-center space-x-1.5 text-xs text-emerald-700 font-bold">
                <QrCode className="w-4 h-4" />
                <span>QR Verified</span>
              </div>
              <span className="text-[10px] font-mono text-slate-400 truncate max-w-[140px]">
                {w.qrCodeString}
              </span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

