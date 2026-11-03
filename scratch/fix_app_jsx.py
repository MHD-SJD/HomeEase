import re

with open("admin/src/App.jsx", "rb") as f:
    raw = f.read()

# Normalize line endings
text = raw.replace(b"\r\r\n", b"\n").replace(b"\r\n", b"\n").decode("utf-8")

# 1. Add states for editing
m_state = re.search(r"const\s+\[activePostModal,\s*setActivePostModal\]\s*=\s*useState\(null\);", text)
assert m_state, "activePostModal state not found"
pos_state = m_state.end()
text = text[:pos_state] + "\n  const [editingCustomer, setEditingCustomer] = useState(null);\n  const [editingProvider, setEditingProvider] = useState(null);" + text[pos_state:]

# 2. Add customer & provider approve/reject/edit handlers
m_toggle = re.search(r"const\s+handleToggleCustomerStatus\s*=\s*\([^)]*\)\s*=>\s*\{[\s\S]*?\n\s*\};", text)
assert m_toggle, "handleToggleCustomerStatus not found"

new_handlers = """  const handleApproveCustomer = async (customerId) => {
    try {
      const res = await AdminApi.approveCustomer(customerId);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? { ...c, approvalStatus: 'approved', status: 'Active' }
            : c
        )
      );
      setStats((prev) => ({
        ...prev,
        activeCustomers: (prev.activeCustomers || 0) + 1,
      }));
      alert('✓ Customer registration approved successfully! Customer can now log in.');
    } catch (e) {
      console.error(e);
      alert('Error approving customer registration.');
    }
  };

  const handleRejectCustomer = async (customerId) => {
    if (!window.confirm('Are you sure you want to reject this customer registration?')) return;
    try {
      await AdminApi.rejectCustomer(customerId);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? { ...c, approvalStatus: 'rejected', status: 'Suspended' }
            : c
        )
      );
      alert('Customer registration rejected.');
    } catch (e) {
      console.error(e);
      alert('Error rejecting customer registration.');
    }
  };

  const handleToggleCustomerStatus = async (customerId) => {
    try {
      const res = await AdminApi.toggleCustomerStatus(customerId);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? {
                ...c,
                status: res?.status || (c.status === 'Active' ? 'Suspended' : 'Active'),
                approvalStatus: 'approved',
              }
            : c
        )
      );
    } catch (e) {
      console.error(e);
    }
  };

  const handleSaveCustomer = async (customerId, updatedData) => {
    try {
      await AdminApi.updateCustomer(customerId, updatedData);
      setCustomers((prev) =>
        prev.map((c) =>
          c.id === customerId
            ? {
                ...c,
                firstName: updatedData.first_name,
                lastName: updatedData.last_name,
                name: `${updatedData.first_name} ${updatedData.last_name}`.trim(),
                phone: updatedData.phone,
                city: updatedData.city,
                address: updatedData.address,
              }
            : c
        )
      );
      alert('✓ Customer details updated successfully!');
    } catch (e) {
      console.error(e);
      alert('Error updating customer details.');
    }
  };

  const handleRejectProvider = async (providerId) => {
    if (!window.confirm('Are you sure you want to reject this provider verification request?')) return;
    try {
      await AdminApi.rejectProvider(providerId);
      setProviders((prev) =>
        prev.map((p) =>
          p.id === providerId
            ? { ...p, verificationStatus: 'Rejected', isAvailable: false }
            : p
        )
      );
      setStats((prev) => ({
        ...prev,
        pendingVerifications: Math.max(0, (prev.pendingVerifications || 1) - 1),
      }));
      alert('Provider application has been rejected.');
    } catch (e) {
      console.error(e);
      alert('Error rejecting provider application.');
    }
  };

  const handleSaveProvider = async (providerId, updatedData) => {
    try {
      await AdminApi.updateProvider(providerId, updatedData);
      setProviders((prev) =>
        prev.map((p) =>
          p.id === providerId
            ? {
                ...p,
                name: `${updatedData.first_name} ${updatedData.last_name}`.trim(),
                phone: updatedData.phone,
                category: updatedData.category,
                headline: updatedData.headline,
                city: updatedData.city,
                district: updatedData.district,
                hourlyRate: updatedData.hourly_rate,
                bio: updatedData.bio,
              }
            : p
        )
      );
      alert('✓ Provider details updated successfully!');
    } catch (e) {
      console.error(e);
      alert('Error updating provider details.');
    }
  };"""

text = text[:m_toggle.start()] + new_handlers + text[m_toggle.end():]

# 3. Update <ProvidersView /> wiring
m_pv = re.search(r"<ProvidersView\b[\s\S]*?/>", text)
assert m_pv, "<ProvidersView /> not found"
new_pv = """<ProvidersView
              providers={providers}
              onInspectProvider={(prv) => setActiveProviderModal(prv)}
              onVerifyProvider={handleVerifyProvider}
              onRejectProvider={handleRejectProvider}
              onSuspendProvider={handleSuspendProvider}
              onReactivateProvider={handleReactivateProvider}
              onEditProvider={(prv) => setEditingProvider(prv)}
            />"""
text = text[:m_pv.start()] + new_pv + text[m_pv.end():]

# 4. Update <CustomersView /> wiring
m_cv = re.search(r"<CustomersView\b[\s\S]*?/>", text)
assert m_cv, "<CustomersView /> not found"
new_cv = """<CustomersView
              customers={customers}
              onApproveCustomer={handleApproveCustomer}
              onRejectCustomer={handleRejectCustomer}
              onToggleStatus={handleToggleCustomerStatus}
              onEditCustomer={(cust) => setEditingCustomer(cust)}
            />"""
text = text[:m_cv.start()] + new_cv + text[m_cv.end():]

# 5. Update <ProviderModal /> to pass onReject
m_pm = re.search(r"<ProviderModal\b[\s\S]*?/>", text)
assert m_pm, "<ProviderModal /> not found"
new_pm = """<ProviderModal
          provider={activeProviderModal}
          onClose={() => setActiveProviderModal(null)}
          onVerify={handleVerifyProvider}
          onSuspend={handleSuspendProvider}
          onReactivate={handleReactivateProvider}
          onReject={handleRejectProvider}
        />"""
text = text[:m_pm.start()] + new_pm + text[m_pm.end():]

# 6. Add <CustomerEditModal /> and <ProviderEditModal /> before closing </div>
div_pos = text.rfind("</div>\n\n  );")
if div_pos == -1:
    div_pos = text.rfind("</div>\n  );")
if div_pos == -1:
    div_pos = text.rfind("</div>")

assert div_pos != -1, "closing div not found"

edit_modals = """
      {editingCustomer && (
        <CustomerEditModal
          customer={editingCustomer}
          isOpen={!!editingCustomer}
          onClose={() => setEditingCustomer(null)}
          onSave={handleSaveCustomer}
        />
      )}

      {editingProvider && (
        <ProviderEditModal
          provider={editingProvider}
          isOpen={!!editingProvider}
          onClose={() => setEditingProvider(null)}
          onSave={handleSaveProvider}
        />
      )}
"""

text = text[:div_pos] + edit_modals + text[div_pos:]

with open("admin/src/App.jsx", "w", encoding="utf-8", newline="\n") as f:
    f.write(text)

print("admin/src/App.jsx updated successfully!")
