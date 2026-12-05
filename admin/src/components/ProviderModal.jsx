import React, { useState } from 'react';
import {
  X,
  ShieldCheck,
  ShieldAlert,
  FileCheck,
  Star,
  MapPin,
  Phone,
  Mail,
  Award,
  Wallet,
  CheckCircle,
  Ban,
  Clock,
  Briefcase
} from 'lucide-react';

export default function ProviderModal({ provider, onClose, onVerify, onSuspend, onReactivate, onReject }) {
  const [suspensionReason, setSuspensionReason] = useState('');
  const [showSuspendInput, setShowSuspendInput] = useState(false);

  if (!provider) return null;

  const handleVerify = () => {
    onVerify(provider.id);
    onClose();
  };

  const handleSuspend = () => {
    if (!suspensionReason.trim()) {
      alert('Please specify why this provider is being suspended.');
      return;
    }
    onSuspend(provider.id, suspensionReason);
    onClose();
  };

  const handleReactivate = () => {
    onReactivate(provider.id);
    onClose();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/60 backdrop-blur-sm animate-fade-in">
      <div className="bg-white w-full max-w-3xl rounded-2xl shadow-2xl border border-slate-200 overflow-hidden flex flex-col max-h-[92vh]">
        {/* Header */}
        <div className="bg-gradient-to-r from-[#173D2F] to-[#2D6A4F] px-6 py-4 text-white flex items-center justify-between">
          <div className="flex items-center space-x-3">
            <div className="p-2 bg-emerald-500/20 rounded-xl border border-emerald-400/30">
              <ShieldCheck className="w-5 h-5 text-emerald-300" />
            </div>
            <div>
              <h3 className="text-lg font-bold">Provider Verification & Profile Audit</h3>
              <p className="text-xs text-emerald-200/80">ID: {provider.id} • {provider.type}</p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="p-1.5 rounded-lg text-emerald-200 hover:text-white hover:bg-white/10 transition"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Content Body */}
        <div className="p-6 overflow-y-auto space-y-6">
          {/* Main Card */}
          <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between p-4 rounded-xl bg-slate-50 border border-slate-200 gap-4">
            <div className="flex items-center space-x-4">
              <img
                src={provider.avatar || `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(provider.name || 'P')}`}
                alt={provider.name}
                onError={(e) => {
                  e.currentTarget.onerror = null;
                  e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(provider.name || 'P')}`;
                }}
                className="w-16 h-16 rounded-full object-cover ring-4 ring-[#2D6A4F]/20"
              />
              <div>
                <div className="flex items-center space-x-2">
                  <h4 className="font-bold text-lg text-[#1A3C5E]">{provider.name}</h4>
                  <span className="px-2 py-0.5 rounded text-[11px] font-bold bg-[#E8F8F8] text-[#00838F] border border-teal-200">
                    {provider.category}
                  </span>
                </div>
                <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-500 mt-1">
                  <span className="flex items-center gap-1">
                    <MapPin className="w-3.5 h-3.5 text-slate-400" />
                    {provider.city}, Sri Lanka
                  </span>
                  <span className="flex items-center gap-1">
                    <Phone className="w-3.5 h-3.5 text-slate-400" />
                    {provider.phone}
                  </span>
                  <span className="flex items-center gap-1">
                    <Mail className="w-3.5 h-3.5 text-slate-400" />
                    {provider.email}
                  </span>
                </div>
              </div>
            </div>

            <div className="flex sm:flex-col items-center sm:items-end justify-between w-full sm:w-auto">
              <span className={`px-3 py-1 rounded-full text-xs font-bold uppercase tracking-wider ${
                provider.verificationStatus === 'Verified' ? 'bg-emerald-100 text-emerald-800 border border-emerald-300' :
                provider.verificationStatus === 'Suspended' ? 'bg-rose-100 text-rose-800 border border-rose-300' :
                'bg-amber-100 text-amber-800 border border-amber-300 animate-pulse'
              }`}>
                {provider.verificationStatus}
              </span>
              <span className="text-[11px] text-slate-400 mt-1">Joined: {provider.joinedDate}</span>
            </div>
          </div>

          {/* Quick Metrics */}
          <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
            <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 text-center">
              <span className="text-[11px] text-slate-400 font-semibold block">Customer Rating</span>
              <div className="flex items-center justify-center space-x-1 mt-1 text-amber-500 font-extrabold text-lg">
                <Star className="w-4 h-4 fill-amber-400 stroke-amber-500" />
                <span>{provider.rating > 0 ? provider.rating.toFixed(1) : 'New'}</span>
              </div>
              <span className="text-[10px] text-slate-400">{provider.reviewsCount} reviews</span>
            </div>

            <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 text-center">
              <span className="text-[11px] text-slate-400 font-semibold block">Jobs Completed</span>
              <span className="text-lg font-extrabold text-[#1A3C5E] mt-1 block">
                {provider.jobsCompleted}
              </span>
              <span className="text-[10px] text-emerald-600 font-medium">100% verified</span>
            </div>

            <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 text-center">
              <span className="text-[11px] text-slate-400 font-semibold block">Active Bookings</span>
              <span className="text-lg font-extrabold text-teal-700 mt-1 block">
                {provider.activeBookings}
              </span>
              <span className="text-[10px] text-slate-400">In real-time</span>
            </div>

            <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 text-center">
              <span className="text-[11px] text-slate-400 font-semibold block">Wallet Balance</span>
              <span className="text-lg font-extrabold text-[#1B4D3E] mt-1 block">
                LKR {provider.walletBalance.toLocaleString()}
              </span>
              <span className="text-[10px] text-slate-400">In-app balance</span>
            </div>
          </div>

          {/* KYC & Verification Documents (Mandatory as per Proposal Chapter 3 & 7) */}
          <div className="space-y-3">
            <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
              <FileCheck className="w-4 h-4 text-[#2D6A4F]" />
              KYC & Credential Verification Files
            </h4>

            {/* Document 1: NIC */}
            <div className="p-3.5 rounded-xl border border-slate-200 bg-white flex items-center justify-between">
              <div>
                <span className="text-xs font-bold text-slate-800">National Identity Card (NIC)</span>
                <p className="text-[11px] text-slate-500 font-mono">NIC #: {provider.nic || '199044901928'}</p>
              </div>
              <span className="px-2 py-0.5 rounded text-[11px] font-bold bg-emerald-100 text-emerald-800 border border-emerald-300">
                Verified
              </span>
            </div>

            {/* Document 2: Police Clearance */}
            <div className="p-3.5 rounded-xl border border-slate-200 bg-white flex items-center justify-between">
              <div>
                <span className="text-xs font-bold text-slate-800">Sri Lanka Police Clearance Certificate</span>
                <p className="text-[11px] text-slate-500">{provider.policeClearance}</p>
              </div>
              <span className={`px-2 py-0.5 rounded text-[11px] font-bold ${
                provider.policeClearance?.includes('Verified')
                  ? 'bg-emerald-100 text-emerald-800 border border-emerald-300'
                  : 'bg-amber-100 text-amber-800 border border-amber-300'
              }`}>
                {provider.policeClearance?.includes('Verified') ? 'Cleared' : 'Pending Audit'}
              </span>
            </div>

            {/* Document 3: Trade / Caregiving Cert */}
            <div className="p-3.5 rounded-xl border border-slate-200 bg-white flex items-center justify-between">
              <div>
                <span className="text-xs font-bold text-slate-800">Professional Qualification / License</span>
                <p className="text-[11px] text-slate-500">{provider.tradeCert}</p>
              </div>
              <span className="px-2 py-0.5 rounded text-[11px] font-bold bg-teal-100 text-teal-800 border border-teal-300">
                NVQ / SLMC Verified
              </span>
            </div>
          </div>

          {/* Suspension reason if applicable */}
          {provider.suspensionReason && (
            <div className="p-4 rounded-xl bg-rose-50 border border-rose-200 text-xs">
              <span className="font-bold text-rose-800 block mb-1">Account Suspended Reason:</span>
              <p className="text-rose-700">{provider.suspensionReason}</p>
            </div>
          )}

          {/* Suspension input if toggled */}
          {showSuspendInput && (
            <div className="p-4 rounded-xl bg-rose-50 border border-rose-300 space-y-3">
              <span className="text-xs font-bold text-rose-800 uppercase block">Provide Reason for Suspension</span>
              <textarea
                value={suspensionReason}
                onChange={(e) => setSuspensionReason(e.target.value)}
                placeholder="E.g., Repeated customer complaints, no-show at scheduled booking, policy violation..."
                className="w-full p-2.5 bg-white border border-rose-300 rounded-lg text-xs text-slate-800 placeholder-slate-400 focus:outline-none focus:ring-2 focus:ring-rose-500"
                rows={2}
              />
              <div className="flex justify-end space-x-2">
                <button
                  onClick={() => setShowSuspendInput(false)}
                  className="px-3 py-1.5 text-xs text-slate-600 hover:text-slate-800"
                >
                  Cancel
                </button>
                <button
                  onClick={handleSuspend}
                  className="px-3 py-1.5 bg-rose-600 hover:bg-rose-700 text-white rounded-lg text-xs font-bold"
                >
                  Confirm Suspension
                </button>
              </div>
            </div>
          )}
        </div>

        {/* Action Footer */}
        <div className="px-6 py-4 bg-slate-50 border-t border-slate-200 flex items-center justify-between">
          <button
            onClick={onClose}
            className="px-4 py-2 text-xs font-medium text-slate-600 hover:text-slate-800 hover:bg-slate-200 rounded-xl transition"
          >
            Close
          </button>

          <div className="flex items-center space-x-2">
            {provider.verificationStatus === 'Pending Verification' && (
              <>
                <button
                  onClick={() => {
                    if (onReject) {
                      onReject(provider.id);
                      onClose();
                    }
                  }}
                  className="px-4 py-2 border border-rose-300 bg-rose-50 hover:bg-rose-100 text-rose-700 rounded-xl text-xs font-bold flex items-center gap-1.5 transition"
                >
                  <XCircle className="w-4 h-4" />
                  <span>Reject Application</span>
                </button>
                <button
                  onClick={handleVerify}
                  className="px-5 py-2 bg-gradient-to-r from-emerald-600 to-[#2D6A4F] hover:from-emerald-700 text-white rounded-xl text-xs font-bold shadow-md flex items-center gap-2 transition"
                >
                  <CheckCircle className="w-4 h-4" />
                  <span>Verify & Activate Provider</span>
                </button>
              </>
            )}

            {provider.verificationStatus === 'Verified' && !showSuspendInput && (
              <button
                onClick={() => setShowSuspendInput(true)}
                className="px-4 py-2 border border-rose-300 bg-rose-50 hover:bg-rose-100 text-rose-700 rounded-xl text-xs font-bold flex items-center gap-1.5 transition"
              >
                <Ban className="w-4 h-4" />
                <span>Suspend Provider</span>
              </button>
            )}

            {provider.verificationStatus === 'Suspended' && (
              <button
                onClick={handleReactivate}
                className="px-5 py-2 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl text-xs font-bold shadow flex items-center gap-1.5 transition"
              >
                <CheckCircle className="w-4 h-4" />
                <span>Re-activate Provider Account</span>
              </button>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}

