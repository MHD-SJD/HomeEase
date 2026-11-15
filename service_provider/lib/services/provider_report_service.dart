import '../models/customer_order.dart';
import 'api_client.dart';
import 'api_config.dart';
import 'auth_service.dart';

/// Reports always load fresh, authenticated provider orders, never demo caches.
class ProviderReportService {
  Future<List<CustomerOrder>> loadOrders() async {
    final token = ApiClient().authToken;
    final providerId = AuthService().providerId;
    if (!AuthService().isAuthenticated ||
        token == null ||
        token.startsWith('mock-')) {
      throw const ApiException(
        message: 'Please sign in to generate your reports.',
      );
    }
    final response = await ApiClient().get(ApiConfig.orders);
    if (ApiClient().authToken != token ||
        AuthService().providerId != providerId) {
      throw const ApiException(
        message: 'Your account changed. Please generate the report again.',
      );
    }
    final dynamic rows = response is List
        ? response
        : response is Map<String, dynamic>
        ? response['orders'] ?? response['data']
        : null;
    if (rows is! List) {
      throw const ApiException(
        message: 'Unable to read report data. Please try again.',
      );
    }
    return rows
        .whereType<Map<String, dynamic>>()
        .where((row) {
          // The orders endpoint is session scoped. Also reject explicit ownership
          // mismatches if the API includes a provider identifier.
          final owner =
              row['providerId'] ?? row['provider_id'] ?? row['provider'];
          final ownerId = owner is Map ? owner['id'] ?? owner['_id'] : owner;
          return ownerId == null ||
              (providerId != null && ownerId.toString() == providerId);
        })
        .map(CustomerOrder.fromJson)
        .toList();
  }
}
