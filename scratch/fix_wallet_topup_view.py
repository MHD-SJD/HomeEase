with open("admin/src/views/WalletTopUpView.jsx", "rb") as f:
    raw = f.read()

text = raw.replace(b"\r\r\n", b"\n").replace(b"\r\n", b"\n").decode("utf-8")

old_x = """                            <button
                              onClick={() => onReviewTopUp(req)}
                              title="Reject Request"
                              className="px-2 py-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-lg font-bold text-xs transition"
                            >
                              <X className="w-3.5 h-3.5" />
                            </button>"""

new_x = """                            <button
                              onClick={() => {
                                const reason = window.prompt(`Reject top-up request ${req.referenceNumber} for ${req.providerName}? Enter rejection reason:`, 'Invalid bank slip or unverified transaction');
                                if (reason && reason.trim()) {
                                  onRejectTopUp(req.id, reason.trim());
                                }
                              }}
                              title="Reject Request"
                              className="px-2 py-1.5 bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 rounded-lg font-bold text-xs transition"
                            >
                              <X className="w-3.5 h-3.5" />
                            </button>"""

assert old_x in text, "old_x not found"
text = text.replace(old_x, new_x)

with open("admin/src/views/WalletTopUpView.jsx", "w", encoding="utf-8", newline="\n") as f:
    f.write(text)

print("WalletTopUpView.jsx updated successfully!")

