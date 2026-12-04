import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service_provider/models/customer_job_post_model.dart';
import 'package:service_provider/models/customer_order.dart';
import 'package:service_provider/pages/jobs_page.dart';
import 'package:service_provider/services/api_client.dart';
import 'package:service_provider/services/customer_job_post_service.dart';
import 'package:service_provider/services/order_service.dart';

void main() {
  test(
    'demo jobs support quotation approval and work stages offline',
    () async {
      final demo = CustomerJobPostService.demo();
      await demo.refresh();
      expect(demo.errorMessage, isNull);
      expect(demo.availablePostsCount, 3);
      expect(demo.approvedJobs.length, 1);
      final post = demo.posts.first;
      final quote = CustomerPostQuotation(
        postId: post.id,
        proposedPrice: 6200,
        estimatedDuration: '2 Hours',
        warrantyMonths: 3,
        proposedDate: post.preferredDate,
        proposedTime: post.preferredTime,
        message: 'Test repair',
        providerName: 'Demo Provider',
        yearsOfExperience: '5 Years',
        providerRating: 4.8,
        reviewCount: 12,
      );
      expect(await demo.submitQuotation(post.id, quote), isTrue);
      expect(post.quotation!.status, 'pending');
      demo.simulateCustomerDecision(post.id, approved: true);
      expect(demo.approvedJobs.length, 2);
      final order = demo.approvedJobs.last;
      expect(order.numericAmount, 6200);
      expect(await OrderService().markEnRoute(order), isTrue);
      expect(await OrderService().markArrivedAtWorkplace(order), isTrue);
      expect(order.hasArrived, isTrue);
      OrderService().saveOrderEvidencePhotos(order.id, [
        {'category': 'Before Work', 'imageData': 'test-photo-bytes'},
      ]);
      expect(await OrderService().startJobWork(order), isTrue);
      expect(order.status, OrderStatus.inProgress);
      expect(await OrderService().completeJob(order), isTrue);
      await demo.refresh();
      expect(demo.approvedJobs.length, 1);
    },
  );

  testWidgets(
    'demo screen displays sample data and simulates customer approval',
    (tester) async {
      final demo = CustomerJobPostService.demo();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: JobsPage(postService: demo, showAppBar: true)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Testing mode'), findsOneWidget);
      expect(find.textContaining('Network error'), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('jobs-section-Pending')),
      );
      await tester.tap(find.byKey(const ValueKey('jobs-section-Pending')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Test: customer approves'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Test: customer approves'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test: customer approves'));
      await tester.pumpAndSettle();
      expect(demo.approvedJobs.length, 2);
      expect(find.text('Approved & scheduled'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  late CustomerJobPostService service;
  late List<Map<String, dynamic>> quotes;
  late List<Map<String, dynamic>> jobs;
  late bool failSend;
  late List<Map<String, dynamic>> sent;

  setUp(() {
    quotes = [];
    jobs = [];
    failSend = false;
    sent = [];
    service = CustomerJobPostService.withTransport(
      get: (path) async => switch (path) {
        '/provider/profile' => {'id': 'provider-1'},
        '/orders' => [
          {
            'id': 'post-1',
            'orderNumber': 'ORD-123',
            'status': 'pending',
            'customerName': 'Customer',
            'title': 'Repair leaking pipe',
            'category': 'Plumbing',
            'description': 'Replace damaged joint',
            'address': 'Colombo',
            'date': '2026-11-15',
            'time': '10:00 AM - 12:00 PM',
          },
          {'id': 'direct-1', 'orderNumber': 'BK-123'},
        ],
        '/provider/jobs' => {'activeJobs': jobs},
        '/requests/post-1/quotations' => quotes,
        _ => throw StateError('Unexpected endpoint: $path'),
      },
      post: (path, body) async {
        expect(path, '/orders/post-1/quotation');
        sent.add(body);
        if (failSend) throw const ApiException(message: 'Offline');
        return {'quotationId': 'quote-1', 'success': true};
      },
    );
  });

  CustomerPostQuotation quotation() => CustomerPostQuotation(
    postId: 'post-1',
    proposedPrice: 6500,
    estimatedDuration: '2 - 3 Hours',
    warrantyMonths: 3,
    proposedDate: '2026-11-15',
    proposedTime: '10:00 AM - 12:00 PM',
    message: 'Replace joint and pressure test',
    providerName: 'Provider',
    yearsOfExperience: '5',
    providerRating: 4.8,
    reviewCount: 10,
  );

  Map<String, dynamic> booking() => {
    'id': 'booking-1',
    'title': 'Repair leaking pipe',
    'category': 'Plumbing',
    'status': 'Confirmed',
    'customerName': 'Customer',
    'customerPhone': '0771234567',
    'date': '2026-11-15',
    'time': '10:00 AM - 12:00 PM',
    'address': 'Colombo',
    'amount': 6500,
    'notes': 'Replace damaged joint',
  };

  test('sending stays pending and never creates an approved job', () async {
    await service.refresh();
    expect(service.posts.length, 1);
    expect(await service.submitQuotation('post-1', quotation()), isTrue);
    expect(service.posts.single.quotation!.status, 'pending');
    expect(service.approvedJobs, isEmpty);
    expect(sent.single['amount'], 6500);
    expect(sent.single['notes'], contains('Warranty: 3 months'));
    expect(await service.submitQuotation('post-1', quotation()), isFalse);
    expect(sent.length, 1);
  });

  test('failed send leaves the opportunity available for retry', () async {
    await service.refresh();
    failSend = true;
    expect(await service.submitQuotation('post-1', quotation()), isFalse);
    expect(service.posts.single.isQuoteSent, isFalse);
    expect(service.errorMessage, 'Offline');
    failSend = false;
    expect(await service.submitQuotation('post-1', quotation()), isTrue);
  });

  test(
    'approval uses assigned booking id, agreed fee and actual schedule',
    () async {
      quotes.add({
        'id': 'quote-1',
        'provider_id': 'provider-1',
        'status': 'accepted',
        'price': 6500,
      });
      jobs.add(booking());
      await service.refresh();
      expect(service.posts.single.quotation!.isApproved, isTrue);
      final job = service.approvedJobs.single;
      expect(job.id, 'booking-1');
      expect(job.status, OrderStatus.accepted);
      expect(job.numericAmount, 6500);
      expect(job.scheduledDate, DateTime(2026, 11, 15));
      expect(job.time, '2026-11-15, 10:00 AM - 12:00 PM');
      expect(job.description, 'Replace damaged joint');
    },
  );

  test(
    'another provider acceptance does not approve this provider quote',
    () async {
      quotes.addAll([
        {
          'id': 'other',
          'provider_id': 'provider-2',
          'status': 'accepted',
          'price': 6000,
        },
        {
          'id': 'mine',
          'provider_id': 'provider-1',
          'status': 'rejected',
          'price': 6500,
        },
      ]);
      await service.refresh();
      expect(service.posts.single.quotation!.isRejected, isTrue);
      expect(service.approvedJobs, isEmpty);
    },
  );

  test('pending quote is restored from server on refresh', () async {
    quotes.add({
      'id': 'quote-1',
      'provider_id': 'provider-1',
      'status': 'pending',
      'price': 6500,
    });
    await service.refresh();
    expect(service.quotedPostsCount, 1);
    expect(service.availablePostsCount, 0);
    expect(service.posts.single.quotation!.id, 'quote-1');
  });

  testWidgets('narrow Jobs page shows pending and approved sections', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    quotes.add({
      'id': 'quote-1',
      'provider_id': 'provider-1',
      'status': 'pending',
      'price': 6500,
    });
    await tester.pumpWidget(
      MaterialApp(home: JobsPage(postService: service, showAppBar: true)),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('jobs-section-Pending')),
    );
    await tester.tap(find.byKey(const ValueKey('jobs-section-Pending')));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for customer approval'), findsOneWidget);
    expect(find.text('Send Quotation'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byType(ListTile));
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(find.text('Pending Customer Approval'), findsOneWidget);
    expect(tester.takeException(), isNull);
    Navigator.of(tester.element(find.text('Pending Customer Approval'))).pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('jobs-section-Approved')),
    );
    await tester.tap(find.byKey(const ValueKey('jobs-section-Approved')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No approved jobs yet.'), findsOneWidget);
    jobs.add(booking());
    await service.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Customer approved'), findsOneWidget);
    expect(find.text('Agreed amount: LKR 6500.00'), findsOneWidget);
    expect(find.text('2026-11-15, 10:00 AM - 12:00 PM'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
