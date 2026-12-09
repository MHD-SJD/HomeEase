import React, { useState } from 'react';
import {
  FileText,
  MapPin,
  Calendar,
  DollarSign,
  Search,
  Sparkles,
  Eye,
  Clock,
  User,
  Image as ImageIcon,
  CheckCircle,
  ArrowRight,
  ChevronDown,
  ChevronUp
} from 'lucide-react';

export default function CustomerPostsView({
  customerPosts,
  onInspectPost,
  onAddCategory,
}) {
  const [filterCategory, setFilterCategory] = useState('All');
  const [searchQuery, setSearchQuery] = useState('');
  const [expandedIds, setExpandedIds] = useState({});

  const toggleExpand = (id) => {
    setExpandedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const customRequestsCount = customerPosts.filter((p) => p.isCustomCategory).length;

  const filteredPosts = customerPosts.filter((post) => {
    if (filterCategory === 'Custom Requests') {
      if (!post.isCustomCategory) return false;
    } else if (filterCategory !== 'All' && post.category !== filterCategory) {
      return false;
    }
    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchTitle = (post.title || '').toLowerCase().includes(q);
      const matchCustomer = (post.customerName || '').toLowerCase().includes(q);
      const matchLocation = (post.location || post.address || post.city || '').toLowerCase().includes(q);
      const matchCategory = (post.category || '').toLowerCase().includes(q);
      if (!matchTitle && !matchCustomer && !matchLocation && !matchCategory) return false;
    }
    return true;
  });

  const totalBidsCount = customerPosts.reduce((acc, p) => acc + (p.bids?.length || p.quotationsCount || 0), 0);

  return (
    <div className="p-8 space-y-6 max-w-7xl mx-auto">
      {/* Overview Banner */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Customer Posts</span>
          <span className="text-2xl font-black text-[#1A3C5E] mt-1 block">{customerPosts.length} Requests</span>
          <span className="text-xs text-slate-400">Reverse marketplace postings</span>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs">
          <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">Total Provider Proposals</span>
          <span className="text-2xl font-black text-teal-700 mt-1 block">{totalBidsCount} Bids</span>
          <span className="text-xs text-slate-400">Competitive quotations submitted</span>
        </div>

        <div className={`p-5 rounded-2xl border shadow-xs transition ${
          customRequestsCount > 0 ? 'bg-amber-50/70 border-amber-300' : 'bg-white border-slate-200/90'
        }`}>
          <div className="flex items-center justify-between">
            <span className="text-xs font-bold text-slate-500 uppercase tracking-wider block">Custom Category Requests</span>
            {customRequestsCount > 0 && (
              <span className="px-2 py-0.5 rounded-full text-[10px] font-black bg-amber-200 text-amber-900 animate-pulse">
                Action Needed
              </span>
            )}
          </div>
          <span className={`text-2xl font-black mt-1 block ${customRequestsCount > 0 ? 'text-amber-900' : 'text-emerald-700'}`}>
            {customRequestsCount} Pending
          </span>
          <span className="text-xs text-slate-500">
            {customRequestsCount > 0 ? 'Customer requested new trades via "Other"' : 'All posts match official categories'}
          </span>
        </div>
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-slate-200 pb-3">
        <div className="flex items-center space-x-2 overflow-x-auto">
          {['All', ...(customRequestsCount > 0 ? ['Custom Requests'] : []), 'Plumber', 'Electrician', 'Home Cleaning', 'Elderly Care'].map((cat) => (
            <button
              key={cat}
              onClick={() => setFilterCategory(cat)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition whitespace-nowrap cursor-pointer ${
                filterCategory === cat
                  ? cat === 'Custom Requests'
                    ? 'bg-amber-600 text-white shadow-xs'
                    : 'bg-[#2D6A4F] text-white shadow-xs'
                  : cat === 'Custom Requests'
                    ? 'bg-amber-100 text-amber-800 hover:bg-amber-200 font-black'
                    : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
              }`}
            >
              {cat === 'Custom Requests' ? `✨ Custom Requests (${customRequestsCount})` : cat}
            </button>
          ))}
        </div>

        <div className="relative">
          <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search posts or customer..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Posts Cards Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
        {filteredPosts.map((post) => (
          <div
            key={post.id}
            className={`p-5 rounded-2xl bg-white border shadow-xs hover:shadow-md transition flex flex-col justify-between ${
              post.isCustomCategory ? 'border-amber-300 ring-1 ring-amber-200' : 'border-slate-200/90'
            }`}
          >
            <div>
              {/* Custom Category Approval Banner */}
              {post.isCustomCategory && (
                <div className="mb-3 p-2.5 rounded-xl bg-gradient-to-r from-amber-50 to-orange-50 border border-amber-300 flex items-center justify-between gap-2 animate-fade-in">
                  <div className="flex items-center gap-2">
                    <span className="px-2 py-0.5 rounded-md bg-amber-200 text-amber-900 text-[10px] font-black uppercase">
                      ✨ New Trade ("Other")
                    </span>
                    <span className="text-xs font-black text-[#1A3C5E] underline">
                      {post.category}
                    </span>
                  </div>
                  <button
                    onClick={(e) => {
                      e.stopPropagation();
                      onAddCategory?.(post.category, post);
                    }}
                    className="px-2.5 py-1 bg-[#2D6A4F] hover:bg-[#1B4D3E] text-white rounded-lg text-[11px] font-bold shadow-xs flex items-center gap-1 cursor-pointer transition whitespace-nowrap"
                    title="Accept & add this custom trade to Customer 'Who Need' list"
                  >
                    <CheckCircle className="w-3 h-3 text-emerald-300" />
                    <span>+ Accept & Add to List</span>
                  </button>
                </div>
              )}

              {/* Header */}
              <div className="flex items-start justify-between gap-2 mb-3">
                <div className="flex items-center space-x-2">
                  <span className={`px-2.5 py-0.5 rounded-full text-[11px] font-bold border ${
                    post.isCustomCategory ? 'bg-amber-100 text-amber-900 border-amber-300' : 'bg-[#E8F8F8] text-[#00838F] border-teal-200'
                  }`}>
                    {post.isCustomCategory ? `Custom: ${post.category}` : post.category}
                  </span>
                  <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold ${
                    post.status === 'Open for Bidding' || post.status === 'open' ? 'bg-amber-100 text-amber-800' : 'bg-emerald-100 text-emerald-800'
                  }`}>
                    {post.status}
                  </span>
                </div>
                <span className="text-[11px] text-slate-400 font-mono">{post.postId || post.id}</span>
              </div>

              {/* Title & Compact Summary */}
              <h3 className="font-bold text-[#1A3C5E] text-base mb-2">{post.title}</h3>

              {/* Compact 1-Line Meta + View More Toggle */}
              <div className="flex items-center justify-between text-xs text-slate-600 bg-slate-50 px-3 py-2 rounded-xl border border-slate-100 mb-3">
                <span className="flex items-center gap-1.5 truncate">
                  <User className="w-3.5 h-3.5 text-slate-400 shrink-0" />
                  <span className="font-semibold text-slate-800 truncate">{post.customerName}</span>
                  <span className="text-slate-300">•</span>
                  <span className="text-[#2D6A4F] font-medium shrink-0">{post.preferredDate}</span>
                </span>
                <button
                  onClick={() => toggleExpand(post.id)}
                  className="text-[11px] font-bold text-[#2D6A4F] inline-flex items-center gap-0.5 shrink-0 ml-2 cursor-pointer"
                >
                  <span>{expandedIds[post.id] ? 'Show Less' : 'View More'}</span>
                  {expandedIds[post.id] ? (
                    <ChevronUp className="w-3.5 h-3.5" />
                  ) : (
                    <ChevronDown className="w-3.5 h-3.5" />
                  )}
                </button>
              </div>

              {/* Expandable Full Details */}
              {expandedIds[post.id] && (
                <div className="space-y-2 mb-3 text-xs bg-[#F8FBF9] p-3 rounded-xl border border-emerald-100/70">
                  {post.description && (
                    <p className="text-slate-600 leading-relaxed">{post.description}</p>
                  )}
                  <div className="flex items-center justify-between text-slate-500 pt-1">
                    <span className="flex items-center gap-1">
                      <MapPin className="w-3.5 h-3.5 text-slate-400" />
                      <span>{post.location}</span>
                    </span>
                    <span>{post.customerPhone}</span>
                  </div>
                  {post.photos && post.photos.length > 0 && (
                    <div className="flex items-center space-x-1.5 text-[11px] text-slate-500 pt-1">
                      <ImageIcon className="w-3.5 h-3.5 text-slate-400" />
                      <span>{post.photos.length} customer photo(s) attached</span>
                    </div>
                  )}
                </div>
              )}

              {/* Budget vs Proposals */}
              <div className="flex items-center justify-between border-t border-slate-100 pt-3 mb-3">
                <div>
                  <span className="text-[10px] text-slate-400 uppercase font-bold block">Budget</span>
                  <span className="text-sm font-black text-[#1B4D3E]">
                    {post.customerBudget > 0 ? `LKR ${post.customerBudget.toLocaleString()}` : 'Open for Quotes'}
                  </span>
                </div>

                <div className="text-right">
                  <span className="text-[10px] text-slate-400 uppercase font-bold block">Proposals</span>
                  <span className="text-xs font-bold text-teal-700 flex items-center gap-1 justify-end">
                    <Sparkles className="w-3.5 h-3.5 text-amber-500" />
                    <span>{post.bids?.length || 0} bids</span>
                  </span>
                </div>
              </div>
            </div>

            {/* Actions */}
            <div className="flex items-center space-x-2 pt-2 border-t border-slate-100">
              <button
                onClick={() => onInspectPost(post)}
                className="flex-1 px-4 py-2 bg-slate-100 hover:bg-[#2D6A4F] hover:text-white text-slate-700 rounded-xl text-xs font-bold transition flex items-center justify-center gap-1.5 cursor-pointer"
              >
                <Eye className="w-3.5 h-3.5" />
                <span>View Post & Proposals</span>
              </button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
