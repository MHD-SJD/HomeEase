import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sembast/sembast_io.dart';
import 'package:service_provider/models/customer_order.dart';
import 'package:service_provider/models/job_schedule.dart';
import 'package:service_provider/models/warranty_and_quotation.dart';
import 'package:service_provider/pages/final_invoice_page.dart';
import 'package:service_provider/services/local_photo_service.dart';
import 'package:service_provider/services/local_state_store.dart';
import 'package:service_provider/services/order_service.dart';

const tinyPhoto =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aP1sAAAAASUVORK5CYII=';
CustomerOrder job(
  String id, {
  String time = '2030-01-15, 10:00 AM - 12:00 PM',
  OrderStatus status = OrderStatus.accepted,
}) => CustomerOrder(
  id: id,
  clientName: 'Test Customer',
  clientPhone: '0771234567',
  clientAddress: 'Colombo',
  serviceType: 'Plumbing',
  description: 'Repair valve',
  time: time,
  amount: 'LKR 5200.00',
  status: status,
);
InvoiceModel invoice(CustomerOrder j, {double extra = 0, String reason = ''}) =>
    InvoiceModel(
      invoiceNumber: 'INV-${j.id}',
      orderId: j.id,
      clientName: j.clientName,
      serviceType: j.serviceType,
      baseEstimatePrice: j.numericAmount,
      partsItems: const [],
      additionalLaborCost: extra,
      additionalCostReason: reason,
      warrantyId: 'W-${j.id}',
      warrantyDuration: '3 months',
    );

void main() {
  test(
    'local database reopens with jobs, notes, photos and invoice drafts intact',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'provider-local-test-',
      );
      final path = '${directory.path}/state.db';
      final order = job('persist');
      final service = OrderService.forTesting(orders: [order]);
      service.saveWorkNotes(order, 'Existing valve photographed');
      service.saveOrderEvidencePhotos(order.id, [
        {'category': 'Before Work', 'imageData': tinyPhoto},
      ]);
      service.saveInvoiceDraft(order.id, {
        'extra': '700',
        'reason': 'Extra testing',
      });
      var db = await databaseFactoryIo.openDatabase(path);
      final store = LocalStateStore();
      await store.initialize(database: db);
      await store.write('orders', service.exportLocalState());
      await store.flush();
      await db.close();
      db = await databaseFactoryIo.openDatabase(path);
      final reopened = LocalStateStore();
      await reopened.initialize(database: db);
      final restored = OrderService.forTesting(
        snapshot: reopened.read('orders'),
      );
      expect(
        restored.orders.single.completionNotes,
        'Existing valve photographed',
      );
      expect(
        restored.getOrderEvidencePhotos(order.id).single['imageData'],
        tinyPhoto,
      );
      expect(restored.invoiceDraft(order.id)!['reason'], 'Extra testing');
      await db.close();
      await directory.delete(recursive: true);
    },
  );

  test(
    'picker stores actual decodable image bytes and handles cancellation',
    () async {
      final data = await LocalPhotoService.pick(
        source: ImageSource.gallery,
        owner: 'photo-test',
        category: 'Before Work',
        select: () async =>
            XFile.fromData(base64Decode(tinyPhoto), name: 'test.png'),
      );
      expect(base64Decode(data!), base64Decode(tinyPhoto));
      expect(
        await LocalPhotoService.pick(
          source: ImageSource.gallery,
          owner: 'photo-test',
          category: 'Before Work',
          select: () async => null,
        ),
        isNull,
      );
    },
  );

  test('job cannot start without real before-work evidence', () async {
    final order = job('gate')..hasArrived = true;
    final service = OrderService.forTesting(orders: [order]);
    service.saveOrderEvidencePhotos(order.id, [
      {'category': 'Before Work', 'title': 'fake label'},
    ]);
    expect(await service.startJobWork(order), isFalse);
    expect(order.status, OrderStatus.accepted);
    service.saveOrderEvidencePhotos(order.id, [
      {'category': 'Before Work', 'imageData': tinyPhoto},
    ]);
    expect(await service.startJobWork(order), isTrue);
  });

  test(
    'timer uses wall time after restore and freezes on completion',
    () async {
      final order = job('timer', status: OrderStatus.inProgress)
        ..workStartedAt = DateTime(2030, 1, 15, 10);
      final service = OrderService.forTesting(orders: [order]);
      expect(
        service.elapsedWorkSeconds(order, at: DateTime(2030, 1, 15, 11)),
        3600,
      );
      final restored = OrderService.forTesting(
        snapshot: service.exportLocalState(),
      );
      expect(
        restored.elapsedWorkSeconds(
          restored.orders.single,
          at: DateTime(2030, 1, 15, 11),
        ),
        3600,
      );
      order.workEndedAt = DateTime(2030, 1, 15, 10, 30);
      expect(
        service.elapsedWorkSeconds(order, at: DateTime(2030, 1, 20)),
        1800,
      );
    },
  );

  test('overlapping jobs are blocked; adjacent jobs and reasoned rescheduling work', () async {
    final busy = job('busy');
    final candidate = job('candidate', time: '2030-01-15, 11:00 AM - 01:00 PM');
    final service = OrderService.forTesting(orders: [busy, candidate]);
    expect(service.canAccept(candidate), isFalse);
    expect(
      service.rescheduleJob(
        candidate,
        DateTime(2030, 1, 15, 12),
        DateTime(2030, 1, 15, 14),
        '',
      ),
      isFalse,
    );
    expect(
      service.rescheduleJob(
        candidate,
        DateTime(2030, 1, 15, 12),
        DateTime(2030, 1, 15, 14),
        'Customer requested later time',
      ),
      isTrue,
    );
    expect(service.scheduleConflict(candidate), isNull);
    expect(JobSchedule.fromOrder(candidate)!.start.hour, 12);
    expect(service.cancelJob(candidate, ''), isFalse);
    expect(service.cancelJob(candidate, 'Unable to attend'), isTrue);
    expect(candidate.executionStageLabel, 'Cancelled');
  });

  test(
    'invoice requires completion and extra-charge reasons; payment is separate',
    () async {
      final order = job('invoice', status: OrderStatus.inProgress)
        ..workStartedAt = DateTime.now().subtract(const Duration(minutes: 10));
      final service = OrderService.forTesting(orders: [order]);
      expect(await service.saveInvoice(invoice(order)), isFalse);
      expect(await service.completeJob(order), isTrue);
      expect(order.executionStageLabel, contains('Invoice pending'));
      expect(await service.saveInvoice(invoice(order, extra: 600)), isFalse);
      expect(
        await service.saveInvoice(
          invoice(order, extra: 600, reason: 'Extra leak testing'),
        ),
        isTrue,
      );
      expect(
        order.numericAmount,
        5200,
      ); // The agreed amount never becomes the total.
      expect(order.executionStageLabel, 'Awaiting payment');
      expect(
        await service.recordCustomerPayment(order, paymentMethod: 'unknown'),
        isFalse,
      );
      expect(
        await service.recordCustomerPayment(order, paymentMethod: 'Card Pay'),
        isTrue,
      );
      expect(service.getInvoice(order.id)!.grandTotal, 5800);
      expect(
        await service.recordCustomerPayment(order, paymentMethod: 'Cash'),
        isFalse,
      );
      final restored = OrderService.forTesting(
        snapshot: service.exportLocalState(),
      );
      expect(restored.orders.single.paymentStatus, 'Paid');
      expect(restored.getInvoice(order.id)!.isPaid, isTrue);
    },
  );

  testWidgets(
    'invoice form blocks unexplained charges and supports test payment on mobile',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final order = job('invoice-widget', status: OrderStatus.completed);
      OrderService().registerAssignedOrder(order);
      await tester.pumpWidget(
        MaterialApp(home: FinalInvoicePage(order: order)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('invoice-extra')),
        '600',
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('send-invoice')),
        300,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const ValueKey('send-invoice')));
      await tester.pumpAndSettle();
      expect(OrderService().getInvoice(order.id), isNull);
      await tester.ensureVisible(
        find.byKey(const ValueKey('invoice-extra-reason')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('invoice-extra-reason')),
        'Extra testing',
      );
      tester.testTextInput.hide();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('send-invoice')),
        250,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const ValueKey('send-invoice')));
      await tester.pumpAndSettle();
      expect(order.paymentStatus, 'Invoice Sent');
      await tester.pump(const Duration(seconds: 5));
      await tester.scrollUntilVisible(
        find.text('Test: customer payment'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Test: customer payment'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Card Pay'));
      await tester.pumpAndSettle();
      expect(order.paymentStatus, 'Paid');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
