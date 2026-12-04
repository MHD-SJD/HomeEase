import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service_provider/models/customer_job_post_model.dart';
import 'package:service_provider/models/customer_order.dart';
import 'package:service_provider/models/post_inquiry_model.dart';
import 'package:service_provider/models/service_post_model.dart';
import 'package:service_provider/services/service_post_service.dart';
import 'package:service_provider/services/customer_job_post_service.dart';
import 'package:service_provider/pages/post_inquiries_page.dart';
import 'package:service_provider/pages/job_details_page.dart';
import 'package:service_provider/services/order_service.dart';

void main() {
  late ServicePostService service;
  late ServicePostModel post;

  setUp(() {
    service = ServicePostService.demo();
    post = ServicePostModel(
      id: 'DEMO-POST-${DateTime.now().microsecondsSinceEpoch}',
      title: 'Plumbing repair service',
      category: 'Plumbing',
      price: 4500,
      description: 'Repair leaks, replace fittings and test pressure.',
      serviceArea: 'Colombo',
      sampleImages: ['Test service photo'],
    );
  });

  CustomerPostQuotation quote(PostInquiryModel inquiry) =>
      CustomerPostQuotation(
        postId: inquiry.postId,
        proposedPrice: 5200,
        estimatedDuration: '2 Hours',
        warrantyMonths: 6,
        proposedDate: inquiry.preferredDate,
        proposedTime: '02:00 PM - 04:00 PM',
        message: 'Replace valve and test water pressure.',
        providerName: 'Test Provider',
        yearsOfExperience: '5 Years',
        providerRating: 4.8,
        reviewCount: 12,
      );

  test('publish, edit, pause and delete service posts stay local', () async {
    expect(await service.createService(post), isTrue);
    expect(service.services.first.title, post.title);
    expect(service.services.first.sampleImages, ['Test service photo']);
    post.title = 'Updated plumbing service';
    expect(await service.updateService(post), isTrue);
    expect(service.services.first.title, 'Updated plumbing service');
    expect(await service.toggleServiceStatus(post), isTrue);
    expect(service.simulateInquiry(post.id), isNull);
    expect(await service.toggleServiceStatus(post), isTrue);
    expect(service.simulateInquiry(post.id)!.postId, post.id);
    expect(await service.deleteService(post.id), isTrue);
    expect(service.services.where((p) => p.id == post.id), isEmpty);
  });

  test('customer approval requires separate provider acceptance before becoming a job', () async {
    await service.createService(post);
    final inquiry = service.simulateInquiry(post.id)!;
    expect(service.acceptInquiry(inquiry.id), isNull);
    expect(
      service.submitQuotationForInquiry(inquiry.id, 5200, quote(inquiry)),
      isTrue,
    );
    expect(inquiry.status, InquiryStatus.quoted);
    expect(service.acceptInquiry(inquiry.id), isNull);
    expect(
      service.submitQuotationForInquiry(inquiry.id, 5200, quote(inquiry)),
      isFalse,
    );
    final before = CustomerJobPostService().approvedJobs.length;
    service.simulateCustomerDecision(inquiry.id, approved: true);
    expect(inquiry.status, InquiryStatus.accepted);
    expect(CustomerJobPostService().approvedJobs.length, before);
    final order = service.acceptInquiry(inquiry.id)!;
    expect(inquiry.status, InquiryStatus.assigned);
    expect(order.status, OrderStatus.accepted);
    expect(order.numericAmount, 5200);
    expect(order.agreedWarrantyMonths, 6);
    expect(order.description, contains(inquiry.description));
    expect(order.time, contains('02:00 PM - 04:00 PM'));
    addTearDown(() => OrderService().cancelJob(order, 'End of isolated test'));
    expect(
      CustomerJobPostService().approvedJobs
          .where((o) => o.id == order.id)
          .length,
      1,
    );
    expect(service.acceptInquiry(inquiry.id), isNull);
  });

  test('declined quotations cannot be accepted', () async {
    await service.createService(post);
    final inquiry = service.simulateInquiry(post.id)!;
    service.submitQuotationForInquiry(inquiry.id, 5200, quote(inquiry));
    service.simulateCustomerDecision(inquiry.id, approved: false);
    expect(inquiry.status, InquiryStatus.declined);
    expect(service.acceptInquiry(inquiry.id), isNull);
    service.simulateCustomerDecision(inquiry.id, approved: true);
    expect(inquiry.status, InquiryStatus.declined);
  });

  testWidgets(
    'inquiries show approval, provider acceptance and the work page on mobile',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await service.createService(post);
      final inquiry = service.simulateInquiry(post.id)!;
      service.submitQuotationForInquiry(inquiry.id, 5200, quote(inquiry));
      await tester.pumpWidget(
        MaterialApp(
          home: PostInquiriesPage(filterByPostId: post.id, service: service),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Quotation Sent'), findsOneWidget);
      await tester.ensureVisible(find.text('Test: customer approves'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test: customer approves'));
      await tester.pumpAndSettle();
      expect(find.text('Accept job & open work'), findsOneWidget);
      expect(inquiry.status, InquiryStatus.accepted);
      await tester.ensureVisible(find.text('Accept job & open work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept job & open work'));
      await tester.pumpAndSettle();
      expect(find.byType(JobDetailsPage), findsOneWidget);
      expect(inquiry.status, InquiryStatus.assigned);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
