import 'package:flutter/material.dart';

import '../models/customer_order.dart';
import '../models/job_schedule.dart';
import '../services/order_service.dart';
import '../services/api_config.dart';

class JobActions {
  static Future<bool> cancel(BuildContext context, CustomerOrder order) async {
    final reason = TextEditingController();
    final form = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel job'),
        content: Form(
          key: form,
          child: TextFormField(
            controller: reason,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Cancellation reason'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Enter a reason' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep job'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Cancel job'),
          ),
        ],
      ),
    );
    final saved =
        accepted == true && OrderService().cancelJob(order, reason.text);
    WidgetsBinding.instance.addPostFrameCallback((_) => reason.dispose());
    return saved;
  }

  static Future<bool> reschedule(
    BuildContext context,
    CustomerOrder order,
  ) async {
    final now = DateTime.now();
    final current = JobSchedule.fromOrder(order)?.start ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null || !context.mounted) return false;
    final startTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: 'New start time',
    );
    if (startTime == null || !context.mounted) return false;
    final endTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (startTime.hour + 2) % 24,
        minute: startTime.minute,
      ),
      helpText: 'New end time (same day)',
    );
    if (endTime == null || !context.mounted) return false;
    final reason = TextEditingController();
    final form = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reschedule visit'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ApiConfig.frontendDemoMode)
                const Text(
                  'Testing: updates this local visit only. The customer is not notified.',
                ),
              TextFormField(
                controller: reason,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Reason for changing the visit',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a reason' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Save new time'),
          ),
        ],
      ),
    );
    final saved =
        confirmed == true &&
        OrderService().rescheduleJob(
          order,
          DateTime(
            date.year,
            date.month,
            date.day,
            startTime.hour,
            startTime.minute,
          ),
          DateTime(
            date.year,
            date.month,
            date.day,
            endTime.hour,
            endTime.minute,
          ),
          reason.text,
        );
    WidgetsBinding.instance.addPostFrameCallback((_) => reason.dispose());
    if (confirmed == true && !saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            OrderService().errorMessage ?? 'Could not reschedule the visit.',
          ),
        ),
      );
    }
    return saved;
  }
}
