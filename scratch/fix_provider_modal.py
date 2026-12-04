with open("admin/src/components/ProviderModal.jsx", "rb") as f:
    raw = f.read()

text = raw.replace(b"\r\r\n", b"\n").replace(b"\r\n", b"\n").decode("utf-8")

old_sig = "export default function ProviderModal({ provider, onClose, onVerify, onSuspend, onReactivate }) {"
new_sig = "export default function ProviderModal({ provider, onClose, onVerify, onSuspend, onReactivate, onReject }) {"
assert old_sig in text, "old_sig not found"
text = text.replace(old_sig, new_sig)

old_pending_btn = """            {provider.verificationStatus === 'Pending Verification' && (
              <button
                onClick={handleVerify}
                className="px-5 py-2 bg-gradient-to-r from-emerald-600 to-[#2D6A4F] hover:from-emerald-700 text-white rounded-xl text-xs font-bold shadow-md flex items-center gap-2 transition"
              >
                <CheckCircle className="w-4 h-4" />
                <span>Verify & Activate Provider</span>
              </button>
            )}"""

new_pending_btn = """            {provider.verificationStatus === 'Pending Verification' && (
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
            )}"""

assert old_pending_btn in text, "old_pending_btn not found"
text = text.replace(old_pending_btn, new_pending_btn)

with open("admin/src/components/ProviderModal.jsx", "w", encoding="utf-8", newline="\n") as f:
    f.write(text)

print("ProviderModal.jsx updated successfully!")

