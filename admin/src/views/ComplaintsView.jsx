import React, { useState } from 'react';
import {
  Star,
  MessageSquare,
  Search,
  MapPin,
  Calendar,
  ChevronDown,
  ChevronUp,
  ThumbsUp,
} from 'lucide-react';

export default function ComplaintsView({ reviews = [] }) {
  const [ratingFilter, setRatingFilter] = useState('all'); // 'all', '5', '4', 'low'
  const [searchQuery, setSearchQuery] = useState('');
  const [expandedIds, setExpandedIds] = useState({});

  const toggleExpand = (id) => {
    setExpandedIds((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const filteredReviews = reviews.filter((r) => {
    const rating = Number(r.rating || 0);
    if (ratingFilter === '5' && rating < 4.5) return false;
    if (ratingFilter === '4' && (rating < 3.5 || rating >= 4.5)) return false;
    if (ratingFilter === 'low' && rating >= 3.5) return false;

    if (searchQuery.trim()) {
      const q = searchQuery.toLowerCase();
      const matchCust = (r.customerName || '').toLowerCase().includes(q);
      const matchProv = (r.providerName || '').toLowerCase().includes(q);
      const matchCat = (r.providerCategory || '').toLowerCase().includes(q);
      const matchComment = (r.comment || '').toLowerCase().includes(q);
      if (!matchCust && !matchProv && !matchCat && !matchComment) return false;
    }
    return true;
  });

  const totalCount = reviews.length;
  const avgRating =
    totalCount > 0
      ? (reviews.reduce((sum, r) => sum + Number(r.rating || 0), 0) / totalCount).toFixed(1)
      : '0.0';
  const fiveStarCount = reviews.filter((r) => Number(r.rating || 0) >= 4.5).length;

  const renderStars = (rating) => {
    const rounded = Math.round(Number(rating || 0));
    return (
      <div className="flex items-center space-x-0.5">
        {[1, 2, 3, 4, 5].map((n) => (
          <Star
            key={n}
            className={`w-3.5 h-3.5 ${
              n <= rounded ? 'text-amber-400 fill-amber-400' : 'text-slate-200'
            }`}
          />
        ))}
      </div>
    );
  };

  return (
    <div className="p-6 lg:p-8 space-y-6 max-w-7xl mx-auto">
      {/* Clean 3-Card Summary */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Total Feedback
            </span>
            <span className="text-2xl font-black text-[#1B4D3E] mt-1 block">
              {totalCount} Reviews
            </span>
          </div>
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700">
            <MessageSquare className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              Average Rating
            </span>
            <div className="flex items-center space-x-2 mt-1">
              <span className="text-2xl font-black text-amber-600">{avgRating}</span>
              <Star className="w-5 h-5 text-amber-400 fill-amber-400" />
            </div>
          </div>
          <div className="p-3 rounded-xl bg-amber-50 text-amber-600">
            <Star className="w-5 h-5" />
          </div>
        </div>

        <div className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs flex items-center justify-between">
          <div>
            <span className="text-xs font-bold text-slate-400 uppercase tracking-wider block">
              5-Star Reviews
            </span>
            <span className="text-2xl font-black text-emerald-700 mt-1 block">
              {fiveStarCount}
            </span>
          </div>
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-700">
            <ThumbsUp className="w-5 h-5" />
          </div>
        </div>
      </div>

      {/* Filter Pills & Search */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex items-center space-x-2 overflow-x-auto pb-1">
          {[
            { id: 'all', label: `All (${totalCount})` },
            { id: '5', label: `5 Stars (${fiveStarCount})` },
            { id: '4', label: '4 Stars' },
            { id: 'low', label: '3 Stars & Below' },
          ].map((tab) => (
            <button
              key={tab.id}
              onClick={() => setRatingFilter(tab.id)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold transition whitespace-nowrap cursor-pointer ${
                ratingFilter === tab.id
                  ? 'bg-[#2D6A4F] text-white shadow-xs'
                  : 'bg-white border border-slate-200 text-slate-600 hover:bg-slate-50'
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>

        <div className="relative">
          <Search className="w-3.5 h-3.5 text-slate-400 absolute left-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            placeholder="Search customer, provider, feedback..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full sm:w-64 pl-8 pr-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs text-slate-700 placeholder-slate-400 focus:outline-none focus:ring-1 focus:ring-[#2D6A4F]"
          />
        </div>
      </div>

      {/* Customer Ratings & Feedback Cards */}
      {filteredReviews.length === 0 ? (
        <div className="p-12 text-center bg-white rounded-2xl border border-slate-200 text-xs text-slate-400">
          No customer ratings or feedback found yet.
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {filteredReviews.map((rev) => {
            const isExpanded = !!expandedIds[rev.id];
            const isLongComment = (rev.comment || '').length > 120;

            return (
              <div
                key={rev.id}
                className="p-5 rounded-2xl bg-white border border-slate-200/90 shadow-xs hover:shadow-md transition flex flex-col justify-between space-y-3"
              >
                {/* Header: Customer + Star Rating */}
                <div className="flex items-start justify-between gap-3">
                  <div className="flex items-center space-x-3 min-w-0">
                    <img
                      src={
                        rev.customerAvatar ||
                        `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                          rev.customerName || 'C'
                        )}`
                      }
                      alt={rev.customerName}
                      onError={(e) => {
                        e.currentTarget.onerror = null;
                        e.currentTarget.src = `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(
                          rev.customerName || 'C'
                        )}`;
                      }}
                      className="w-10 h-10 rounded-full object-cover ring-1 ring-slate-200 shrink-0"
                    />
                    <div className="min-w-0">
                      <span className="font-bold text-slate-800 text-xs block truncate">
                        {rev.customerName}
                      </span>
                      <span className="text-[11px] text-slate-400 flex items-center gap-1 mt-0.5">
                        <Calendar className="w-3 h-3" />
                        {rev.createdAt || 'Recent'}
                      </span>
                    </div>
                  </div>

                  <div className="flex items-center space-x-1.5 bg-amber-50 border border-amber-200/80 px-2.5 py-1 rounded-full shrink-0">
                    {renderStars(rev.rating)}
                    <span className="text-xs font-black text-amber-700 ml-1">
                      {Number(rev.rating || 0).toFixed(1)}
                    </span>
                  </div>
                </div>

                {/* Service Provider Strip */}
                <div className="flex items-center justify-between bg-slate-50 px-3 py-2 rounded-xl border border-slate-100 text-xs">
                  <div className="flex items-center space-x-2 min-w-0">
                    <span className="text-slate-400 text-[11px]">Provider:</span>
                    <span className="font-bold text-[#1B4D3E] truncate">
                      {rev.providerName}
                    </span>
                    <span className="text-[10px] font-semibold text-teal-700 bg-teal-50 px-2 py-0.5 rounded shrink-0">
                      {rev.providerCategory}
                    </span>
                  </div>
                  {rev.providerCity && (
                    <span className="text-[11px] text-slate-400 flex items-center gap-0.5 shrink-0 ml-2">
                      <MapPin className="w-3 h-3" />
                      {rev.providerCity}
                    </span>
                  )}
                </div>

                {/* Feedback Comment */}
                <div className="text-xs text-slate-700 leading-relaxed bg-[#F8FBF9] p-3.5 rounded-xl border border-emerald-100/70">
                  {rev.comment ? (
                    <>
                      <p className={isExpanded ? '' : 'line-clamp-2'}>
                        &ldquo;{rev.comment}&rdquo;
                      </p>
                      {isLongComment && (
                        <button
                          onClick={() => toggleExpand(rev.id)}
                          className="mt-1.5 text-[11px] font-bold text-[#2D6A4F] inline-flex items-center gap-0.5 cursor-pointer"
                        >
                          <span>{isExpanded ? 'Show Less' : 'View More'}</span>
                          {isExpanded ? (
                            <ChevronUp className="w-3.5 h-3.5" />
                          ) : (
                            <ChevronDown className="w-3.5 h-3.5" />
                          )}
                        </button>
                      )}
                    </>
                  ) : (
                    <span className="text-slate-400 italic">No written comment provided.</span>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
