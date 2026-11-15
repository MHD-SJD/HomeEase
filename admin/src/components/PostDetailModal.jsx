import React from 'react';
import {
  X,
  FileText,
  MapPin,
  Calendar,
  Clock,
  DollarSign,
  Tag,
  User,
  Star,
  CheckCircle,
  Trash2,
  Sparkles,
  ExternalLink
} from 'lucide-react';

export default function PostDetailModal({ post, onClose, onDeletePost, onAddCategory }) {
  if (!post) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/60 backdrop-blur-sm animate-fade-in">
      <div className="bg-white w-full max-w-3xl rounded-2xl shadow-2xl border border-slate-200 overflow-hidden flex flex-col max-h-[92vh]">
        {/* Header */}
        <div className="bg-gradient-to-r from-[#173D2F] to-[#2D6A4F] px-6 py-4 text-white flex items-center justify-between">
          <div className="flex items-center space-x-3">
            <div className="p-2 bg-emerald-500/20 rounded-xl border border-emerald-400/30">
              <FileText className="w-5 h-5 text-emerald-300" />
            </div>
            <div>
              <h3 className="text-lg font-bold">Customer Service Post & Reverse Bidding</h3>
              <p className="text-xs text-emerald-200/80">Post ID: {post.id} • Posted by {post.customerName}</p>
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
          {/* Custom Category Notification & Quick Approve Banner */}
          {post.isCustomCategory && (
            <div className="p-4 rounded-xl bg-gradient-to-r from-amber-50 to-orange-50 border border-amber-300 shadow-xs flex flex-col sm:flex-row sm:items-center justify-between gap-3 animate-fade-in">
              <div className="space-y-1">
                <div className="flex items-center space-x-2">
                  <span className="px-2 py-0.5 rounded-full text-xs font-black bg-amber-200 text-amber-900">
                    ✨ Customer Custom Request
                  </span>
                  <span className="text-xs font-bold text-slate-700">Requested Category:</span>
                  <span className="text-sm font-black text-[#1B4D3E] underline">{post.category}</span>
                </div>
                <p className="text-xs text-slate-600">
                  Customer selected 'Other' and requested this custom service professional. Click to officially add it to the platform categories.
                </p>
              </div>
              <button
                onClick={() => onAddCategory?.(post.category, post)}
                className="px-4 py-2 bg-gradient-to-r from-[#2D6A4F] to-[#1B4D3E] hover:from-[#1B4D3E] hover:to-[#0F291E] text-white rounded-xl text-xs font-bold shadow-md transition flex items-center justify-center gap-1.5 cursor-pointer whitespace-nowrap"
              >
                <CheckCircle className="w-4 h-4 text-emerald-400" />
                <span>+ Add to Platform Categories</span>
              </button>
            </div>
          )}

          {/* Post Header Card */}
          <div className="p-4 rounded-xl bg-slate-50 border border-slate-200 space-y-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div className="flex items-center space-x-2">
                <span className={`px-2.5 py-0.5 rounded-full text-xs font-bold border ${
                  post.isCustomCategory ? 'bg-amber-100 text-amber-800 border-amber-300' : 'bg-[#E8F8F8] text-[#00838F] border-teal-200'
                }`}>
                  {post.isCustomCategory ? `Custom: ${post.category}` : post.category}
                </span>
                <span className={`px-2.5 py-0.5 rounded-full text-xs font-bold ${
                  post.status === 'Open for Bidding' ? 'bg-amber-100 text-amber-800 border border-amber-300' :
                  post.status === 'Provider Selected' ? 'bg-emerald-100 text-emerald-800 border border-emerald-300' :
                  'bg-slate-100 text-slate-800'
                }`}>
                  {post.status}
                </span>
              </div>
              <span className="text-xs text-slate-400">Created: {post.createdAt || post.postedAt}</span>
            </div>

            <h3 className="text-lg font-bold text-[#1A3C5E]">{post.title}</h3>
            <p className="text-xs text-slate-600 leading-relaxed">{post.description}</p>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 pt-2 text-xs border-t border-slate-200">
              <div className="flex items-center space-x-2 text-slate-600">
                <MapPin className="w-4 h-4 text-[#2D6A4F]" />
                <span>{post.location}</span>
              </div>
              <div className="flex items-center space-x-2 text-slate-600">
                <Calendar className="w-4 h-4 text-[#2D6A4F]" />
                <span>{post.preferredDate} ({post.preferredTime})</span>
              </div>
              <div className="flex items-center space-x-2 text-slate-600">
                <DollarSign className="w-4 h-4 text-emerald-600" />
                <span className="font-bold text-[#1B4D3E]">Budget: LKR {post.customerBudget?.toLocaleString()}</span>
              </div>
            </div>
          </div>

          {/* Uploaded Problem Photos */}
          {post.photos && post.photos.length > 0 && (
            <div className="space-y-2">
              <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider">
                Customer Uploaded Issue Photos ({post.photos.length})
              </h4>
              <div className="grid grid-cols-2 gap-3">
                {post.photos.map((photo, i) => (
                  <div key={i} className="relative rounded-xl overflow-hidden border border-slate-200 h-44 bg-slate-900 group">
                    <img src={photo} alt="Service Issue" className="w-full h-full object-cover" />
                    <a
                      href={photo}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="absolute bottom-2 right-2 p-1.5 bg-black/60 hover:bg-black text-white rounded-lg text-xs"
                    >
                      <ExternalLink className="w-3.5 h-3.5" />
                    </a>
                  </div>
                ))}
              </div>
            </div>
          )}

          {/* Reverse Bids & Proposals Submitted */}
          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider flex items-center gap-1.5">
                <Sparkles className="w-4 h-4 text-amber-500" />
                Provider Proposals & Reverse Bids ({post.bids?.length || 0})
              </h4>
              <span className="text-xs text-slate-400">Proposal ranking active</span>
            </div>

            {post.bids && post.bids.length > 0 ? (
              <div className="space-y-3">
                {post.bids.map((bid) => (
                  <div key={bid.bidId} className="p-4 rounded-xl border border-slate-200 bg-white hover:border-emerald-300 transition space-y-2">
                    <div className="flex items-center justify-between">
                      <div className="flex items-center space-x-3">
                        <div className="w-8 h-8 rounded-full bg-emerald-100 text-emerald-800 font-bold text-xs flex items-center justify-center">
                          {bid.providerName.substring(0, 2).toUpperCase()}
                        </div>
                        <div>
                          <span className="font-bold text-xs text-slate-800">{bid.providerName}</span>
                          <div className="flex items-center space-x-1 text-[11px] text-amber-500">
                            <Star className="w-3 h-3 fill-amber-400 stroke-amber-500" />
                            <span>{bid.providerRating.toFixed(1)}</span>
                            <span className="text-slate-400 font-normal">• ETA: {bid.estimatedTimeArrival}</span>
                          </div>
                        </div>
                      </div>

                      <div className="text-right">
                        <span className="text-sm font-black text-[#1B4D3E]">
                          LKR {bid.proposedPrice.toLocaleString()}
                        </span>
                        <span className={`block text-[10px] font-bold uppercase ${
                          bid.status === 'Accepted' ? 'text-emerald-600' : 'text-slate-400'
                        }`}>
                          {bid.status}
                        </span>
                      </div>
                    </div>
                    <p className="text-xs text-slate-600 bg-slate-50 p-2.5 rounded-lg border border-slate-100">
                      "{bid.message}"
                    </p>
                  </div>
                ))}
              </div>
            ) : (
              <div className="p-6 text-center rounded-xl bg-slate-50 border border-slate-200 text-xs text-slate-500">
                No provider bids submitted yet. The system algorithm is notifying nearby matching technicians.
              </div>
            )}
          </div>
        </div>

        {/* Footer */}
        <div className="px-6 py-4 bg-slate-50 border-t border-slate-200 flex items-center justify-between">
          <button
            onClick={onClose}
            className="px-4 py-2 text-xs font-medium text-slate-600 hover:text-slate-800 hover:bg-slate-200 rounded-xl transition"
          >
            Close
          </button>

          <button
            onClick={() => {
              if (confirm('Are you sure you want to remove this post?')) {
                onDeletePost(post.id);
                onClose();
              }
            }}
            className="px-4 py-2 bg-rose-50 hover:bg-rose-100 border border-rose-300 text-rose-700 rounded-xl text-xs font-bold flex items-center gap-1.5 transition"
          >
            <Trash2 className="w-4 h-4" />
            <span>Remove Post (Spam Moderation)</span>
          </button>
        </div>
      </div>
    </div>
  );
}

