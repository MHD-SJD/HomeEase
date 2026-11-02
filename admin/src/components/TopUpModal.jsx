import React, { useState } from 'react';
import {
  X,
  CheckCircle2,
  XCircle,
  FileText,
  Building,
  CreditCard,
  User,
  Calendar,
  AlertCircle,
  ExternalLink,
  ZoomIn,
  Wallet,
  ArrowRight
} from 'lucide-react';

export default function TopUpModal({ request, onClose, onApprove, onReject }) {
  const [rejectReason, setRejectReason] = useState('');
  const [isRejecting, setIsRejecting] = useState(false);
  const [imageZoomed, setImageZoomed] = useState(false);

  if (!request) return null;

  const handleApprove = () => {
    onApprove(request.id);
    onClose();
  };

  const handleReject = () => {
    if (!rejectReason.trim()) {
      alert('Please provide a reason for rejecting this top-up request.');
      return;
    }
    onReject(request.id, rejectReason);
    onClose();
  };

  const newBalance = (request.currentWalletBalance || 0) + (request.amount || 0);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/60 backdrop-blur-sm animate-fade-in">
      <div className="bg-white w-full max-w-3xl rounded-2xl shadow-2xl border border-slate-200 overflow-hidden flex flex-col max-h-[92vh]">
        {/* Header */}
        <div className="bg-gradient-to-r from-[#173D2F] to-[#2D6A4F] px-6 py-4 text-white flex items-center justify-between">
          <div className="flex items-center space-x-3">
            <div className="p-2 bg-emerald-500/20 rounded-xl border border-emerald-400/30">
              <Wallet className="w-5 h-5 text-emerald-300" />
            </div>
            <div>
              <h3 className="text-lg font-bold">Review Provider Wallet Top-Up</h3>
              <p className="text-xs text-emerald-200/80">Request ID: {request.id} • {request.paymentMethod}</p>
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
          {/* Top-up Status Banner */}
          <div className="flex items-center justify-between p-4 rounded-xl bg-slate-50 border border-slate-200">
            <div className="flex items-center space-x-3">
              <img
                src={request.avatar}
                alt={request.providerName}
                className="w-12 h-12 rounded-full object-cover ring-2 ring-[#2D6A4F]/20"
              />
              <div>
                <h4 className="font-bold text-[#1A3C5E] text-base">{request.providerName}</h4>
                <p className="text-xs text-slate-500">{request.category} • {request.providerPhone}</p>
                <span className="text-[11px] font-mono text-emerald-700 bg-emerald-50 px-2 py-0.5 rounded border border-emerald-200 font-semibold inline-block mt-0.5">
                  ID: {request.providerId}
                </span>
              </div>
            </div>

            <div className="text-right">
              <span className={`px-2.5 py-1 rounded-full text-xs font-bold uppercase tracking-wider ${
                request.status === 'Approved' ? 'bg-emerald-100 text-emerald-800 border border-emerald-300' :
                request.status === 'Rejected' ? 'bg-rose-100 text-rose-800 border border-rose-300' :
                'bg-amber-100 text-amber-800 border border-amber-300 animate-pulse'
              }`}>
                {request.status}
              </span>
              <p className="text-[11px] text-slate-400 mt-1">{request.requestedAt}</p>
            </div>
          </div>

          {/* Amount and Wallet Impact Cards */}
          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div className="p-4 rounded-xl bg-emerald-50/70 border border-emerald-200">
              <p className="text-xs font-semibold text-emerald-800 uppercase tracking-wide">Top-Up Amount</p>
              <p className="text-2xl font-extrabold text-[#1B4D3E] mt-1">
                LKR {request.amount.toLocaleString()}
              </p>
              <p className="text-[11px] text-emerald-700 mt-0.5">Deposit credit to provider</p>
            </div>

            <div className="p-4 rounded-xl bg-slate-50 border border-slate-200">
              <p className="text-xs font-semibold text-slate-500 uppercase tracking-wide">Current Balance</p>
              <p className="text-2xl font-extrabold text-slate-700 mt-1">
                LKR {(request.currentWalletBalance || 0).toLocaleString()}
              </p>
              <p className="text-[11px] text-slate-400 mt-0.5">Before top-up execution</p>
            </div>

            <div className="p-4 rounded-xl bg-teal-50/70 border border-teal-200">
              <p className="text-xs font-semibold text-teal-800 uppercase tracking-wide">Balance After Approval</p>
              <div className="flex items-center space-x-1.5 mt-1">
                <p className="text-2xl font-extrabold text-teal-900">
                  LKR {newBalance.toLocaleString()}
                </p>
              </div>
              <p className="text-[11px] text-teal-700 mt-0.5">Enables immediate bid placements</p>
            </div>
          </div>

          {/* Bank & Payment Information */}
          <div className="p-4 rounded-xl bg-slate-50 border border-slate-200">
            <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider mb-3 flex items-center gap-1.5">
              <Building className="w-4 h-4 text-[#2D6A4F]" />
              Bank Transfer Verification Data
            </h4>
            <div className="grid grid-cols-2 sm:grid-cols-3 gap-3 text-xs">
              <div>
                <span className="text-slate-400 block">Bank Name</span>
                <span className="font-semibold text-slate-800">{request.bankName}</span>
              </div>
              <div>
                <span className="text-slate-400 block">Account Number</span>
                <span className="font-semibold text-slate-800 font-mono">{request.accountNumber}</span>
              </div>
              <div>
                <span className="text-slate-400 block">Transaction Reference #</span>
                <span className="font-bold text-[#1B4D3E] font-mono bg-emerald-50 px-1 py-0.5 rounded border border-emerald-200">
                  {request.referenceNumber}
                </span>
              </div>
            </div>

            {request.notes && (
              <div className="mt-3 pt-3 border-t border-slate-200 text-xs text-slate-600">
                <span className="font-semibold text-slate-700">Provider Note: </span>
                <span>{request.notes}</span>
              </div>
            )}
          </div>

          {/* Bank Deposit Slip Image Evidence Preview */}
          <div className="space-y-2">
            <div className="flex items-center justify-between">
              <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
                <FileText className="w-4 h-4 text-[#2D6A4F]" />
                Bank Deposit Slip / Proof of Payment
              </h4>
              <span className="text-xs text-slate-500 font-mono">{request.slipFileName}</span>
            </div>

            <div className="relative border-2 border-dashed border-slate-300 rounded-xl overflow-hidden bg-slate-900 group">
              <img
                src={request.slipUrl}
                alt="Bank Slip Evidence"
                className={`w-full object-cover transition-transform duration-300 ${
                  imageZoomed ? 'h-96 object-contain bg-black' : 'h-64'
                }`}
              />
              <div className="absolute inset-0 bg-slate-900/40 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center space-x-3">
                <button
                  onClick={() => setImageZoomed(!imageZoomed)}
                  className="px-3 py-1.5 bg-white text-slate-800 rounded-lg text-xs font-semibold shadow flex items-center gap-1.5 hover:bg-slate-100"
                >
                  <ZoomIn className="w-4 h-4" />
                  {imageZoomed ? 'Reset Zoom' : 'Enlarge Slip'}
                </button>
                <a
                  href={request.slipUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="px-3 py-1.5 bg-white text-slate-800 rounded-lg text-xs font-semibold shadow flex items-center gap-1.5 hover:bg-slate-100"
                >
                  <ExternalLink className="w-4 h-4" />
                  Open Full
                </a>
              </div>
            </div>
            <p className="text-[11px] text-slate-500 italic">
              Verification checklist: Verify that the deposit slip date matches, the reference number equals {request.referenceNumber}, and the exact amount of LKR {request.amount.toLocaleString()} is reflected.
            </p>
          </div>

          {/* Rejection Form if toggled */}
          {isRejecting && (
            <div className="p-4 rounded-xl bg-rose-50 border border-rose-200 space-y-3 animate-fade-in">
              <div className="flex items-center space-x-2 text-rose-800 font-bold text-xs uppercase">
                <AlertCircle className="w-4 h-4" />
                <span>Specify Reason for Rejection</span>
              </div>
              <textarea
                value={rejectReason}
                onChange={(e) => setRejectReason(e.target.value)}
                placeholder="E.g., Bank slip unreadable, transaction reference does not appear in bank statement, amount mismatch..."
                className="w-full p-2.5 bg-white border border-rose-300 rounded-lg text-xs text-slate-800 placeholder-slate-400 focus:outline-none focus:ring-2 focus:ring-rose-500"
                rows={3}
              />
              <div className="flex justify-end space-x-2">
                <button
                  onClick={() => setIsRejecting(false)}
                  className="px-3 py-1.5 text-xs text-slate-600 hover:text-slate-800 font-medium"
                >
                  Cancel
                </button>
                <button
                  onClick={handleReject}
                  className="px-4 py-1.5 bg-rose-600 hover:bg-rose-700 text-white rounded-lg text-xs font-bold shadow transition"
                >
                  Confirm Reject Top-Up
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

          {request.status === 'Pending' ? (
            <div className="flex items-center space-x-3">
              {!isRejecting && (
                <button
                  onClick={() => setIsRejecting(true)}
                  className="px-4 py-2 border border-rose-300 bg-rose-50 hover:bg-rose-100 text-rose-700 rounded-xl text-xs font-bold flex items-center gap-1.5 transition"
                >
                  <XCircle className="w-4 h-4" />
                  <span>Reject Request</span>
                </button>
              )}
              <button
                onClick={handleApprove}
                className="px-5 py-2 bg-gradient-to-r from-emerald-600 to-[#2D6A4F] hover:from-emerald-700 hover:to-[#173D2F] text-white rounded-xl text-xs font-bold shadow-md shadow-emerald-950/20 flex items-center gap-2 transition"
              >
                <CheckCircle2 className="w-4 h-4" />
                <span>Approve & Credit LKR {request.amount.toLocaleString()}</span>
              </button>
            </div>
          ) : (
            <div className="text-xs font-semibold text-slate-500">
              This request has already been marked as <span className="font-bold">{request.status}</span>.
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

