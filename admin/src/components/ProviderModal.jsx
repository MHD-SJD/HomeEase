import React, { useState } from 'react';
import {
  X,
  ShieldCheck,
  FileCheck,
  Star,
  MapPin,
  Phone,
  Mail,
  CheckCircle,
  XCircle,
  Ban,
  Briefcase,
  Building2,
  UserCheck,
  Calendar
} from 'lucide-react';

export default function ProviderModal({ provider, onClose, onVerify, onSuspend, onReactivate, onReject }) {
  const [suspensionReason, setSuspensionReason] = useState('');
  const [showSuspendInput, setShowSuspendInput] = useState(false);

  if (!provider) return null;

  const kyc = provider.kycData || {};
  const personal = kyc.personal || {};
  const documents = kyc.documents || {};
  const address = kyc.address || {};
  const skills = kyc.skills || {};
  const bank = kyc.bank || {};

  const nicNumber = personal.nicNumber || provider.nic || 'Not provided';
  const dobRaw = personal.dateOfBirth ? String(personal.dateOfBirth).split('T')[0] : 'Not provided';
  const fullName = personal.fullName || provider.name;
  const contactPhone = personal.contactNumber || provider.phone || 'Not provided';
  const contactEmail = personal.email || provider.email || 'Not provided';

  const permAddress = [address.permanentAddressLine1, address.permanentAddressLine2].filter(Boolean).join(', ') || `${provider.city || 'Colombo'}, ${provider.district || 'Colombo'}`;
  const currAddress = address.sameAsPermanent === false
    ? ([address.currentAddressLine1, address.currentAddressLine2].filter(Boolean).join(', ') || permAddress)
    : permAddress;
  const province = address.province || 'Not provided';
  const postalCode = address.postalCode || 'Not provided';
  const coverageAreas = Array.isArray(address.coverageAreas) && address.coverageAreas.length > 0
    ? address.coverageAreas
    : [provider.city || 'Colombo'];

  const categories = Array.isArray(skills.selectedCategories) && skills.selectedCategories.length > 0
    ? skills.selectedCategories
    : [provider.category || 'General'];
  const yearsExp = skills.yearsOfExperience || (provider.yearsOfExperience ? `${provider.yearsOfExperience} years` : 'Not provided');
  const businessName = skills.businessName || 'Independent Provider';
  const workingHours = skills.workingHours || 'Not specified';
  const availableDays = Array.isArray(skills.availableDays) && skills.availableDays.length > 0
    ? skills.availableDays.join(', ')
    : 'Not specified';
  const specializations = Array.isArray(skills.specializations) && skills.specializations.length > 0
    ? skills.specializations.join(', ')
    : (provider.specializations || 'None listed');
  const bio = skills.bio || provider.bio || 'No bio provided.';

  const bankHolder = bank.accountHolderName || provider.bankAccountName || 'Not provided';
  const bankName = bank.bankName || provider.bankName || 'Not provided';
  const bankBranch = bank.branchName || provider.bankBranch || 'Not provided';
  const bankAccount = bank.accountNumber || provider.bankAccountNumber || 'Not provided';

  const docItems = [
    { label: 'NIC Front Side', doc: documents.nicFront },
    { label: 'NIC Back Side', doc: documents.nicBack },
    { label: 'Live Selfie Verification', doc: documents.selfie },
    ...(address.addressProofDoc ? [{ label: 'Address Proof Document', doc: address.addressProofDoc }] : []),
  ];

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

  const isPendingOrUnverified = ['Pending Verification', 'Not Started', 'Draft'].includes(provider.verificationStatus);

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
              <h3 className="text-lg font-bold">Provider KYC Verification & Profile Audit</h3>
              <p className="text-xs text-emerald-200/80">ID: {provider.providerId || provider.id} • {provider.type}</p>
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
        <div className="p-6 overflow-y-auto space-y-5">
          {/* Main Profile Card */}
          <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between p-4 rounded-xl bg-slate-50 border border-slate-200 gap-4">
            <div className="flex items-center space-x-4">
              <img
                src={provider.avatar || `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(fullName || 'P')}`}
                alt={fullName}
                onError={(e) => {
                  e.currentTarget.onerror = null;
                  e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(fullName || 'P')}`;
                }}
                className="w-16 h-16 rounded-full object-cover ring-4 ring-[#2D6A4F]/20"
              />
              <div>
                <div className="flex items-center space-x-2">
                  <h4 className="font-bold text-lg text-[#1A3C5E]">{fullName}</h4>
                  <span className="px-2 py-0.5 rounded text-[11px] font-bold bg-[#E8F8F8] text-[#00838F] border border-teal-200">
                    {provider.category}
                  </span>
                </div>
                <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-500 mt-1">
                  <span className="flex items-center gap-1">
                    <MapPin className="w-3.5 h-3.5 text-slate-400" />
                    {provider.city}, {provider.district}
                  </span>
                  <span className="flex items-center gap-1">
                    <Phone className="w-3.5 h-3.5 text-slate-400" />
                    {contactPhone}
                  </span>
                  <span className="flex items-center gap-1">
                    <Mail className="w-3.5 h-3.5 text-slate-400" />
                    {contactEmail}
                  </span>
                </div>
              </div>
            </div>

            <div className="flex sm:flex-col items-center sm:items-end justify-between w-full sm:w-auto">
              <span className={`px-3 py-1 rounded-full text-xs font-bold uppercase tracking-wider ${
                provider.verificationStatus === 'Verified' ? 'bg-emerald-100 text-emerald-800 border border-emerald-300' :
                provider.verificationStatus === 'Suspended' || provider.verificationStatus === 'Rejected' ? 'bg-rose-100 text-rose-800 border border-rose-300' :
                'bg-amber-100 text-amber-800 border border-amber-300'
              }`}>
                {provider.verificationStatus}
              </span>
              {provider.joinedDate && (
                <span className="text-[11px] text-slate-400 mt-1">Joined: {provider.joinedDate}</span>
              )}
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
              <span className="text-[10px] text-slate-400">{provider.reviewsCount || 0} reviews</span>
            </div>

            <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 text-center">
              <span className="text-[11px] text-slate-400 font-semibold block">Jobs Completed</span>
              <span className="text-lg font-extrabold text-[#1A3C5E] mt-1 block">
                {provider.jobsCompleted ?? provider.completedJobs ?? 0}
              </span>
              <span className="text-[10px] text-emerald-600 font-medium">Completed bookings</span>
            </div>

            <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 text-center">
              <span className="text-[11px] text-slate-400 font-semibold block">Active Bookings</span>
              <span className="text-lg font-extrabold text-teal-700 mt-1 block">
                {provider.activeBookings ?? 0}
              </span>
              <span className="text-[10px] text-slate-400">In real-time</span>
            </div>

            <div className="p-3 rounded-xl bg-slate-50 border border-slate-200 text-center">
              <span className="text-[11px] text-slate-400 font-semibold block">Wallet Balance</span>
              <span className="text-lg font-extrabold text-[#1B4D3E] mt-1 block">
                LKR {(provider.walletBalance || 0).toLocaleString()}
              </span>
              <span className="text-[10px] text-slate-400">In-app balance</span>
            </div>
          </div>

          {/* 1. KYC Personal & Identity Details */}
          <div className="p-4 rounded-xl border border-slate-200 bg-white space-y-3">
            <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
              <UserCheck className="w-4 h-4 text-[#2D6A4F]" />
              1. Personal & Identity Details
            </h4>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Legal Full Name</span>
                <span className="font-semibold text-slate-800">{fullName}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Sri Lankan NIC Number</span>
                <span className="font-mono font-bold text-slate-800">{nicNumber}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Date of Birth</span>
                <span className="font-semibold text-slate-800">{dobRaw}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Phone & Email</span>
                <span className="font-semibold text-slate-800">{contactPhone} • {contactEmail}</span>
              </div>
            </div>
          </div>

          {/* 2. Uploaded Identity Documents */}
          <div className="p-4 rounded-xl border border-slate-200 bg-white space-y-3">
            <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
              <FileCheck className="w-4 h-4 text-[#2D6A4F]" />
              2. Uploaded KYC Verification Documents
            </h4>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
              {docItems.map((item) => {
                const uploaded = Boolean(item.doc && (item.doc.fileName || item.doc.name || item.doc.path || item.doc.filePath || item.doc.fileUrl));
                const fileName = item.doc?.fileName || item.doc?.name || (uploaded ? 'Uploaded' : 'Not uploaded yet');
                const rawUrl = item.doc?.fileUrl || item.doc?.url || '';
                const apiBase = (import.meta.env.VITE_API_BASE_URL || 'http://localhost:8000/api/v1/admin').replace(/\/api\/v1\/admin\/?$/, '');
                const fullDocUrl = rawUrl
                  ? (rawUrl.startsWith('http') ? rawUrl : `${apiBase}${rawUrl.startsWith('/') ? '' : '/'}${rawUrl}`)
                  : '';
                return (
                  <div key={item.label} className="p-3 rounded-xl border border-slate-200 bg-slate-50/70 flex items-center justify-between gap-2">
                    <div className="min-w-0">
                      <span className="text-xs font-bold text-slate-800 block">{item.label}</span>
                      <p className="text-[11px] text-slate-500 truncate">{fileName}</p>
                    </div>
                    <div className="flex items-center gap-1.5 shrink-0">
                      {fullDocUrl && (
                        <a
                          href={fullDocUrl}
                          target="_blank"
                          rel="noopener noreferrer"
                          className="px-2 py-0.5 rounded bg-[#2D6A4F] hover:bg-[#1B4D3E] text-white text-[10px] font-bold transition"
                        >
                          View
                        </a>
                      )}
                      <span className={`px-2 py-0.5 rounded text-[10px] font-bold whitespace-nowrap ${
                        uploaded
                          ? 'bg-emerald-100 text-emerald-800 border border-emerald-300'
                          : 'bg-amber-100 text-amber-800 border border-amber-300'
                      }`}>
                        {uploaded ? 'Uploaded' : 'Missing'}
                      </span>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>

          {/* 3. Address & Coverage Areas */}
          <div className="p-4 rounded-xl border border-slate-200 bg-white space-y-3">
            <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
              <MapPin className="w-4 h-4 text-[#2D6A4F]" />
              3. Address & Service Coverage
            </h4>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Permanent Address</span>
                <span className="font-semibold text-slate-800">{permAddress}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Current Address</span>
                <span className="font-semibold text-slate-800">{currAddress}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">City / District / Province</span>
                <span className="font-semibold text-slate-800">{address.city || provider.city}, {address.district || provider.district}, {province} ({postalCode})</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold mb-1">Coverage Areas</span>
                <div className="flex flex-wrap gap-1">
                  {coverageAreas.map((area) => (
                    <span key={area} className="px-2 py-0.5 rounded-md bg-emerald-50 text-[#1B4D3E] border border-emerald-200 text-[10px] font-semibold">
                      {area}
                    </span>
                  ))}
                </div>
              </div>
            </div>
          </div>

          {/* 4. Trade Skills & Availability */}
          <div className="p-4 rounded-xl border border-slate-200 bg-white space-y-3">
            <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
              <Briefcase className="w-4 h-4 text-[#2D6A4F]" />
              4. Service Skills & Schedule
            </h4>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Categories & Business</span>
                <span className="font-semibold text-slate-800">{categories.join(', ')} • {businessName}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Experience & Hours</span>
                <span className="font-semibold text-slate-800">{yearsExp} • {workingHours}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Specializations</span>
                <span className="font-semibold text-slate-800">{specializations}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Available Days</span>
                <span className="font-semibold text-slate-800">{availableDays}</span>
              </div>
            </div>
            <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100 text-xs">
              <span className="text-slate-400 block text-[10px] uppercase font-bold">Professional Bio</span>
              <p className="text-slate-700 mt-0.5">{bio}</p>
            </div>
          </div>

          {/* 5. Bank Account Details */}
          <div className="p-4 rounded-xl border border-slate-200 bg-white space-y-3">
            <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
              <Building2 className="w-4 h-4 text-[#2D6A4F]" />
              5. Bank Payout Details
            </h4>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 text-xs">
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Account Holder</span>
                <span className="font-semibold text-slate-800">{bankHolder}</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Bank & Branch</span>
                <span className="font-semibold text-slate-800">{bankName} ({bankBranch})</span>
              </div>
              <div className="p-2.5 rounded-lg bg-slate-50 border border-slate-100 sm:col-span-2">
                <span className="text-slate-400 block text-[10px] uppercase font-bold">Account Number</span>
                <span className="font-mono font-bold text-slate-800">{bankAccount}</span>
              </div>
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
            {isPendingOrUnverified && (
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

            {(provider.verificationStatus === 'Suspended' || provider.verificationStatus === 'Rejected') && (
              <button
                onClick={handleReactivate}
                className="px-5 py-2 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl text-xs font-bold shadow flex items-center gap-1.5 transition"
              >
                <CheckCircle className="w-4 h-4" />
                <span>Re-activate & Verify Provider</span>
              </button>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
