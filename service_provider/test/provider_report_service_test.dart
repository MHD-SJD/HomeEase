import 'package:flutter_test/flutter_test.dart';
import 'package:service_provider/services/api_client.dart';
import 'package:service_provider/services/provider_report_service.dart';

void main() {
  tearDown(() => ApiClient().clearAuthToken());

  test('reports require an authenticated session', () async {
    ApiClient().clearAuthToken();
    await expectLater(
      ProviderReportService().loadOrders(),
      throwsA(isA<ApiException>()),
    );
  });

  test(
    'reports reject demo sessions rather than exporting sample jobs',
    () async {
      ApiClient().setAuthToken('mock-jwt-token-test');
      await expectLater(
        ProviderReportService().loadOrders(),
        throwsA(isA<ApiException>()),
      );
    },
  );
}
