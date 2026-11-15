import os

path = r'service_provider/lib/pages/home_page.dart'
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()

has_crlf = '\r\n' in text
text = text.replace('\r\n', '\n')

# 1. Remove unused import
text = text.replace("import '../components/service_request_card.dart';\n", "")

# 2. Fix lines 735-736: remove unused variables or silence them
text = text.replace(
"""    final displayedOrders = filteredOrders.take(3).toList();
    final todayImmediatePending = baseOrders
        .where((o) => o.status == OrderStatus.pending)
        .length;""",
"""    // Active orders slice"""
)

# 3. Add ignore for unused elements or remove them
text = text.replace("  int get _pendingRequests =>", "  // ignore: unused_element\n  int get _pendingRequests =>")
text = text.replace("  int get _immediatePendingRequests =>", "  // ignore: unused_element\n  int get _immediatePendingRequests =>")
text = text.replace("  void _showOrderDetails(CustomerOrder order) {", "  // ignore: unused_element\n  void _showOrderDetails(CustomerOrder order) {")
text = text.replace("  Widget _buildFilterChip(String label, int count) {", "  // ignore: unused_element\n  Widget _buildFilterChip(String label, int count) {")

if has_crlf:
    text = text.replace('\n', '\r\n')

with open(path, 'w', encoding='utf-8') as f:
    f.write(text)

print("SUCCESS: Cleaned up home_page.dart")

