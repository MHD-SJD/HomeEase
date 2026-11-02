import React, { useState } from 'react';
import {
  ShieldAlert,
  AlertTriangle,
  PhoneCall,
  MapPin,
  Clock,
  CheckCircle2,
  Users,
  Compass,
  Radio,
  ExternalLink,
  ShieldCheck,
  Send
} from 'lucide-react';

export default function SosEmergencyView({
  sosAlerts,
  onResolveSos,
  onDispatchSupport,
}) {
  const [dispatchNote, setDispatchNote] = useState('');

  const activeAlerts = sosAlerts.filter((s) => s.status === 'Active Emergency');

  return (
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Safety Console Header */}
      <div className="p-6 rounded-2xl bg-gradient-to-r from-red-700 via-rose-700 to-red-800 text-white shadow-xl shadow-red-950/20 flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
        <div className="flex items-center space-x-4">
          <div className="p-3 bg-white/20 rounded-2xl backdrop-blur-sm animate-pulse">
            <Radio className="w-8 h-8 text-white" />
          </div>
          <div>
            <div className="flex items-center space-x-2">
              <span className="px-2 py-0.5 rounded text-[10px] font-black uppercase tracking-widest bg-white text-red-700">
                LIVE COMMAND CENTER
              </span>
              <span className="text-xs text-red-200">24/7 HomeEase Safety Incident Protocol</span>
            </div>
            <h2 className="text-xl font-extrabold mt-1">In-App SOS Emergency Protection</h2>
            <p className="text-xs text-red-100">
              Immediate geo-tracked safety monitoring for active home service bookings in Sri Lanka
            </p>
          </div>
        </div>

        <div className="flex items-center space-x-3">
          <a
            href="tel:119"
            className="px-4 py-2.5 bg-white text-red-700 hover:bg-red-50 rounded-xl text-xs font-black shadow transition flex items-center gap-2"
          >
            <PhoneCall className="w-4 h-4" />
            <span>Sri Lanka Police Hotline 119</span>
          </a>
          <a
            href="tel:1990"
            className="px-4 py-2.5 bg-red-900/60 hover:bg-red-900 text-white border border-red-400/40 rounded-xl text-xs font-bold transition flex items-center gap-2"
          >
            <PhoneCall className="w-4 h-4" />
            <span>Suwa Seriya 1990</span>
          </a>
        </div>
      </div>

      {/* Active Incidents Feed */}
      <div className="space-y-6">
        {activeAlerts.length > 0 ? (
          activeAlerts.map((alert) => (
            <div
              key={alert.id}
              className="p-6 rounded-2xl bg-white border-2 border-red-500 shadow-xl shadow-red-100/70 space-y-6"
            >
              {/* Alert Status Banner */}
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 border-b border-slate-100 pb-4">
                <div className="flex items-center space-x-3">
                  <span className="w-3.5 h-3.5 rounded-full bg-red-600 animate-ping"></span>
                  <div>
                    <div className="flex items-center space-x-2">
                      <span className="text-sm font-black text-red-700 uppercase tracking-wide">
                        {alert.severity} • {alert.status}
                      </span>
                      <span className="text-xs text-slate-400 font-mono">Incident ID: {alert.id}</span>
                    </div>
                    <span className="text-xs text-slate-500">{alert.timestamp}</span>
                  </div>
                </div>

                <div className="flex items-center space-x-2">
                  <button
                    onClick={() => onResolveSos(alert.id)}
                    className="px-4 py-2 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl text-xs font-bold shadow-md transition flex items-center gap-1.5"
                  >
                    <CheckCircle2 className="w-4 h-4" />
                    <span>Mark Incident Resolved</span>
                  </button>
                </div>
              </div>

              {/* Grid with 3 columns: Parties Involved, GPS Coordinates & Map, Emergency Contacts */}
              <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 text-xs">
                {/* Col 1: Customer & Provider */}
                <div className="p-4 rounded-xl bg-slate-50 border border-slate-200 space-y-3">
                  <h4 className="font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
                    <Users className="w-4 h-4 text-red-600" />
                    Parties Involved in Service
                  </h4>
                  <div>
                    <span className="text-slate-400 text-[11px] block">Triggered By</span>
                    <span className="font-bold text-slate-800 text-sm block">{alert.triggeredBy}</span>
                    <span className="text-slate-500">{alert.customerPhone}</span>
                  </div>
                  <div className="pt-2 border-t border-slate-200">
                    <span className="text-slate-400 text-[11px] block">Service Provider On-Site</span>
                    <span className="font-bold text-slate-800 text-sm block">{alert.providerName}</span>
                    <span className="text-slate-500">{alert.providerPhone}</span>
                  </div>
                  <div className="pt-2 border-t border-slate-200">
                    <span className="text-slate-400 text-[11px] block">Service Title</span>
                    <span className="font-semibold text-slate-700">{alert.serviceTitle}</span>
                  </div>
                </div>

                {/* Col 2: GPS Location */}
                <div className="p-4 rounded-xl bg-slate-50 border border-slate-200 space-y-3">
                  <h4 className="font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
                    <Compass className="w-4 h-4 text-red-600" />
                    Incident Location (GPS)
                  </h4>
                  <div>
                    <span className="text-slate-400 text-[11px] block">Street Address</span>
                    <span className="font-semibold text-slate-800 block">{alert.location}</span>
                  </div>
                  <div>
                    <span className="text-slate-400 text-[11px] block">Precise Coordinates</span>
                    <span className="font-mono font-bold text-red-700 text-xs bg-red-50 px-2 py-1 rounded border border-red-200 inline-block">
                      {alert.gpsCoordinates}
                    </span>
                  </div>
                  <a
                    href={`https://maps.google.com/?q=${encodeURIComponent(alert.gpsCoordinates)}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1 text-xs text-blue-600 hover:underline font-bold mt-2"
                  >
                    <span>Open in Google Maps Live</span>
                    <ExternalLink className="w-3.5 h-3.5" />
                  </a>
                </div>

                {/* Col 3: Emergency Contacts Notification Status */}
                <div className="p-4 rounded-xl bg-slate-50 border border-slate-200 space-y-3">
                  <h4 className="font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
                    <PhoneCall className="w-4 h-4 text-emerald-600" />
                    Emergency Contacts Broadcast
                  </h4>
                  {alert.emergencyContactsNotified?.map((contact, idx) => (
                    <div key={idx} className="p-2.5 rounded-lg bg-white border border-slate-200 space-y-1">
                      <span className="font-bold text-slate-800 block">{contact.name}</span>
                      <span className="text-slate-500 block">{contact.phone}</span>
                      <span className="text-[10px] font-bold text-emerald-700 bg-emerald-50 px-1.5 py-0.5 rounded border border-emerald-200 inline-block">
                        {contact.status}
                      </span>
                    </div>
                  ))}
                  <div className="text-[11px] text-slate-500 italic">
                    SMS and in-app emergency alert sent automatically with current GPS coordinates.
                  </div>
                </div>
              </div>

              {/* Admin Dispatch Bar */}
              <div className="p-4 rounded-xl bg-red-50 border border-red-200 flex flex-col sm:flex-row items-center justify-between gap-3">
                <div className="flex items-center space-x-2 text-xs text-red-800 font-medium">
                  <AlertTriangle className="w-4 h-4 text-red-600 shrink-0" />
                  <span>Admin Dispatch: Nearest patrol officer / supervisor can be alerted immediately.</span>
                </div>
                <div className="flex items-center space-x-2 w-full sm:w-auto">
                  <button
                    onClick={() => onDispatchSupport(alert.id)}
                    className="w-full sm:w-auto px-4 py-2 bg-red-700 hover:bg-red-800 text-white rounded-xl text-xs font-bold shadow-md transition"
                  >
                    {alert.adminDispatched ? '✓ Supervisor Dispatched' : 'Dispatch Field Supervisor'}
                  </button>
                </div>
              </div>
            </div>
          ))
        ) : (
          <div className="p-12 text-center rounded-2xl bg-white border border-slate-200 shadow-xs space-y-3">
            <div className="w-12 h-12 rounded-full bg-emerald-100 text-emerald-700 flex items-center justify-center mx-auto">
              <ShieldCheck className="w-6 h-6" />
            </div>
            <h3 className="text-base font-bold text-slate-800">All Active Bookings are Safe</h3>
            <p className="text-xs text-slate-500 max-w-md mx-auto">
              No active SOS emergency signals triggered. All registered providers checked-in and monitored with geolocation.
            </p>
          </div>
        )}
      </div>
    </div>
  );
}

