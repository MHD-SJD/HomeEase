import React, { useState, useEffect } from 'react';
import {
  Settings,
  ShieldCheck,
  Percent,
  Clock,
  Wallet,
  PhoneCall,
  Save,
  CheckCircle2,
  Sparkles
} from 'lucide-react';

export default function SettingsView({ serviceCategories = [], settings, onSaveSettings }) {
  const [commissionRate, setCommissionRate] = useState(12);
  const [minTopup, setMinTopup] = useState(1000);
  const [escrowHoldHours, setEscrowHoldHours] = useState(72);
  const [autoReassignMinutes, setAutoReassignMinutes] = useState(15);
  const [emergencyPhone, setEmergencyPhone] = useState('119');
  const [saved, setSaved] = useState(false);

  useEffect(() => {
    if (settings) {
      if (settings.commissionRate != null) setCommissionRate(settings.commissionRate);
      if (settings.minTopupAmount != null) setMinTopup(settings.minTopupAmount);
      if (settings.escrowHoldingDays != null) setEscrowHoldHours(Number(settings.escrowHoldingDays) * 24);
    }
  }, [settings]);

  const handleSave = async (e) => {
    e.preventDefault();
    if (onSaveSettings) {
      await onSaveSettings({
        commission_rate: Number(commissionRate),
        escrow_holding_days: Math.max(1, Math.round(Number(escrowHoldHours) / 24)),
      });
    }
    setSaved(true);
    setTimeout(() => setSaved(false), 3000);
  };

  return (
    <div className="p-8 space-y-6 max-w-5xl mx-auto">
      <div className="flex items-center justify-between border-b border-slate-200 pb-4">
        <div>
          <h2 className="text-xl font-bold text-[#1A3C5E]">Platform Governance & Configuration</h2>
          <p className="text-xs text-slate-500">Configure financial rules, escrow protection policies, and auto-matching parameters</p>
        </div>
        {saved && (
          <span className="px-3 py-1.5 bg-emerald-100 text-emerald-800 rounded-xl text-xs font-bold flex items-center gap-1.5 animate-fade-in">
            <CheckCircle2 className="w-4 h-4 text-emerald-600" />
            <span>Settings Successfully Saved!</span>
          </span>
        )}
      </div>

      <form onSubmit={handleSave} className="space-y-6">
        {/* Card 1: Financial & Wallet Rules */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs space-y-4">
          <h3 className="text-sm font-bold text-[#1A3C5E] uppercase tracking-wider flex items-center gap-2">
            <Wallet className="w-4 h-4 text-[#2D6A4F]" />
            Financial & Provider Wallet Thresholds
          </h3>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="text-xs font-bold text-slate-700 block mb-1">
                Platform Commission Fee (%)
              </label>
              <div className="relative">
                <input
                  type="number"
                  value={commissionRate}
                  onChange={(e) => setCommissionRate(e.target.value)}
                  className="w-full p-2.5 bg-slate-50 border border-slate-200 rounded-xl text-xs font-bold text-slate-800 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
                />
                <span className="absolute right-3 top-1/2 -translate-y-1/2 text-xs font-bold text-slate-400">%</span>
              </div>
              <p className="text-[11px] text-slate-400 mt-1">Deducted from completed jobs upon escrow release</p>
            </div>

            <div>
              <label className="text-xs font-bold text-slate-700 block mb-1">
                Minimum Provider Wallet Top-Up (LKR)
              </label>
              <input
                type="number"
                value={minTopup}
                onChange={(e) => setMinTopup(e.target.value)}
                className="w-full p-2.5 bg-slate-50 border border-slate-200 rounded-xl text-xs font-bold text-slate-800 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
              />
              <p className="text-[11px] text-slate-400 mt-1">Minimum amount required on bank transfer slip</p>
            </div>
          </div>
        </div>

        {/* Card 2: Escrow Protection & Auto-Reassign Policies */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs space-y-4">
          <h3 className="text-sm font-bold text-[#1A3C5E] uppercase tracking-wider flex items-center gap-2">
            <ShieldCheck className="w-4 h-4 text-[#2D6A4F]" />
            Escrow Protection & Smart Continuity
          </h3>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="text-xs font-bold text-slate-700 block mb-1">
                Escrow Auto-Release Window (Hours)
              </label>
              <input
                type="number"
                value={escrowHoldHours}
                onChange={(e) => setEscrowHoldHours(e.target.value)}
                className="w-full p-2.5 bg-slate-50 border border-slate-200 rounded-xl text-xs font-bold text-slate-800 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
              />
              <p className="text-[11px] text-slate-400 mt-1">Hours before completed booking funds auto-release if customer forgets to confirm</p>
            </div>

            <div>
              <label className="text-xs font-bold text-slate-700 block mb-1">
                Smart Auto-Reassignment Trigger (Minutes)
              </label>
              <input
                type="number"
                value={autoReassignMinutes}
                onChange={(e) => setAutoReassignMinutes(e.target.value)}
                className="w-full p-2.5 bg-slate-50 border border-slate-200 rounded-xl text-xs font-bold text-slate-800 focus:outline-none focus:ring-2 focus:ring-[#2D6A4F]"
              />
              <p className="text-[11px] text-slate-400 mt-1">Minutes after booking cancellation before next verified provider is routed</p>
            </div>
          </div>
        </div>

        {/* Card 3: In-App SOS & Emergency Police Hotline */}
        <div className="p-6 rounded-2xl bg-white border border-slate-200/90 shadow-xs space-y-4">
          <h3 className="text-sm font-bold text-[#1A3C5E] uppercase tracking-wider flex items-center gap-2">
            <PhoneCall className="w-4 h-4 text-red-600" />
            In-App SOS Emergency Hotlines
          </h3>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="text-xs font-bold text-slate-700 block mb-1">National Emergency Hotline</label>
              <input
                type="text"
                value={emergencyPhone}
                onChange={(e) => setEmergencyPhone(e.target.value)}
                className="w-full p-2.5 bg-slate-50 border border-slate-200 rounded-xl text-xs font-bold text-slate-800"
              />
              <p className="text-[11px] text-slate-400 mt-1">Direct speed dial on SOS console</p>
            </div>
            <div>
              <label className="text-xs font-bold text-slate-700 block mb-1">Suwa Seriya Ambulance</label>
              <input
                type="text"
                value="1990"
                disabled
                className="w-full p-2.5 bg-slate-100 border border-slate-200 rounded-xl text-xs font-bold text-slate-500"
              />
              <p className="text-[11px] text-slate-400 mt-1">Islandwide medical emergency dispatch</p>
            </div>
          </div>
        </div>

        <div className="flex justify-end">
          <button
            type="submit"
            className="px-6 py-2.5 bg-gradient-to-r from-emerald-600 to-[#2D6A4F] hover:from-emerald-700 hover:to-[#173D2F] text-white rounded-xl text-xs font-bold shadow-md transition flex items-center gap-2"
          >
            <Save className="w-4 h-4" />
            <span>Save Configuration</span>
          </button>
        </div>
      </form>
    </div>
  );
}

