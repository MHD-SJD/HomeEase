import React, { useState } from 'react';
import {
  MessageSquareWarning,
  AlertCircle,
  CheckCircle2,
  Clock,
  ShieldAlert,
  DollarSign,
  User,
  ArrowRight
} from 'lucide-react';

export default function ComplaintsView({
  complaints,
  onResolveComplaint,
}) {
  const [resolutionNote, setResolutionNote] = useState('');
  const [resolvingId, setResolvingId] = useState(null);

  const handleResolve = (id) => {
    if (!resolutionNote.trim()) {
      alert('Please enter a resolution note or action taken.');
      return;
    }
    onResolveComplaint(id, resolutionNote);
    setResolvingId(null);
    setResolutionNote('');
  };

  return (
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Header Banner */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Total Complaints</span>
          <span className="text-2xl font-black text-[#1A3C5E] mt-1 block">{complaints.length} Filed</span>
          <span className="text-xs text-slate-400">Customer & provider grievances</span>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Under Investigation</span>
          <span className="text-2xl font-black text-amber-600 mt-1 block">
            {complaints.filter((c) => c.status === 'Under Investigation').length} Active
          </span>
          <span className="text-xs text-amber-700 font-medium">Escrow protection holds active</span>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Resolved & Arbitrated</span>
          <span className="text-2xl font-black text-emerald-700 mt-1 block">
            {complaints.filter((c) => c.status === 'Resolved').length} Resolved
          </span>
          <span className="text-xs text-emerald-600 font-medium">Settled to user satisfaction</span>
        </div>
      </div>

      {/* Complaints List */}
      <div className="space-y-4">
        {complaints.map((comp) => (
          <div
            key={comp.id}
            className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs space-y-4"
          >
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 border-b border-slate-100 pb-3">
              <div className="flex items-center space-x-3">
                <span className="font-mono text-xs font-bold text-slate-800 bg-slate-100 px-2 py-0.5 rounded">
                  {comp.id}
                </span>
                <span className="font-bold text-sm text-[#1A3C5E]">{comp.category}</span>
                <span className="text-xs text-slate-400">Booking: {comp.bookingId}</span>
              </div>

              <span className={`px-2.5 py-0.5 rounded-full text-[10px] font-bold ${
                comp.status === 'Resolved' ? 'bg-emerald-100 text-emerald-800' : 'bg-amber-100 text-amber-800 animate-pulse'
              }`}>
                {comp.status}
              </span>
            </div>

            <p className="text-xs text-slate-700 leading-relaxed bg-slate-50 p-3.5 rounded-xl border border-slate-100">
              "{comp.description}"
            </p>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 text-xs text-slate-500 pt-1">
              <div>
                <span className="text-slate-400 block">Complainant:</span>
                <span className="font-bold text-slate-800">{comp.customerName}</span>
              </div>
              <div>
                <span className="text-slate-400 block">Reported Provider:</span>
                <span className="font-bold text-slate-800">{comp.providerName}</span>
              </div>
              <div>
                <span className="text-slate-400 block">Escrow Held:</span>
                <span className="font-black text-[#1B4D3E]">
                  {comp.escrowAmountHeld > 0 ? `LKR ${comp.escrowAmountHeld.toLocaleString()}` : 'None'}
                </span>
              </div>
            </div>

            {comp.resolutionNote && (
              <div className="p-3 bg-emerald-50 rounded-xl border border-emerald-200 text-xs text-emerald-800">
                <span className="font-bold block">Arbitration Resolution Note:</span>
                <span>{comp.resolutionNote}</span>
              </div>
            )}

            {comp.status !== 'Resolved' && (
              <div className="pt-2">
                {resolvingId === comp.id ? (
                  <div className="p-3 bg-slate-50 rounded-xl border border-slate-200 space-y-2">
                    <span className="text-xs font-bold text-slate-700 block">Enter Dispute Resolution Terms</span>
                    <input
                      type="text"
                      value={resolutionNote}
                      onChange={(e) => setResolutionNote(e.target.value)}
                      placeholder="E.g. Refunded 50% from escrow to customer and issued provider warning..."
                      className="w-full p-2 bg-white border border-slate-200 rounded-lg text-xs"
                    />
                    <div className="flex justify-end space-x-2">
                      <button
                        onClick={() => setResolvingId(null)}
                        className="px-3 py-1 text-xs text-slate-600 hover:text-slate-800"
                      >
                        Cancel
                      </button>
                      <button
                        onClick={() => handleResolve(comp.id)}
                        className="px-4 py-1.5 bg-emerald-600 hover:bg-emerald-700 text-white rounded-lg text-xs font-bold"
                      >
                        Confirm Resolution
                      </button>
                    </div>
                  </div>
                ) : (
                  <button
                    onClick={() => setResolvingId(comp.id)}
                    className="px-4 py-2 bg-[#2D6A4F] hover:bg-[#1B4D3E] text-white rounded-xl text-xs font-bold shadow-xs transition"
                  >
                    Arbitrate & Resolve Dispute
                  </button>
                )}
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}

