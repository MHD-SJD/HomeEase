import 'package:flutter/material.dart';

import '../models/customer_order.dart';
import '../models/job_schedule.dart';
import '../services/order_service.dart';
import '../services/customer_job_post_service.dart';
import '../components/job_actions.dart';
import 'job_details_page.dart';

class JobSchedulePage extends StatefulWidget {
  const JobSchedulePage({super.key});
  @override
  State<JobSchedulePage> createState() => _JobSchedulePageState();
}

class _JobSchedulePageState extends State<JobSchedulePage> {
  DateTime _day = DateTime.now();
  bool _history = false;
  @override
  void initState() {
    super.initState();
    OrderService().addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    OrderService().removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unique = <String, CustomerOrder>{};
    for (final j in [
      ...CustomerJobPostService().approvedJobs,
      ...OrderService().orders,
    ]) {
      unique[j.id] = j;
    }
    final jobs =
        unique.values
            .where(
              (j) => _history
                  ? j.status == OrderStatus.completed ||
                        j.cancellationReason != null
                  : [
                          OrderStatus.accepted,
                          OrderStatus.inProgress,
                        ].contains(j.status) &&
                        j.isScheduledOn(_day),
            )
            .toList()
          ..sort(
            (a, b) => (JobSchedule.fromOrder(a)?.start ?? a.createdAt)
                .compareTo(JobSchedule.fromOrder(b)?.start ?? b.createdAt),
          );
    return Scaffold(
      appBar: AppBar(title: const Text('Job schedule & history')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Schedule'),
                  icon: Icon(Icons.calendar_month),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('History'),
                  icon: Icon(Icons.history),
                ),
              ],
              selected: {_history},
              onSelectionChanged: (s) => setState(() => _history = s.first),
            ),
            if (!_history)
              CalendarDatePicker(
                initialDate: _day,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
                onDateChanged: (d) => setState(() => _day = d),
              ),
            const SizedBox(height: 12),
            if (jobs.isEmpty)
              Text(
                _history
                    ? 'No completed or cancelled jobs yet.'
                    : 'No scheduled jobs for this day.',
              ),
            ...jobs.map(
              (j) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        j.jobTitle ?? j.serviceType,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(j.clientName),
                      Text(j.time),
                      Text(j.executionStageLabel),
                      if (j.cancellationReason != null)
                        Text('Reason: ${j.cancellationReason}'),
                      if (j.rescheduleReason != null)
                        Text('Visit changed: ${j.rescheduleReason}'),
                      if (!_history &&
                          OrderService().scheduleConflict(j) != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            OrderService().scheduleConflict(j)!,
                            style: TextStyle(color: Colors.orange.shade900),
                          ),
                        ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () {
                              final order = OrderService()
                                  .registerAssignedOrder(j);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => JobDetailsPage(order: order),
                                ),
                              );
                            },
                            child: const Text('Open job'),
                          ),
                          if (j.status == OrderStatus.accepted && !j.isEnRoute)
                            TextButton(
                              onPressed: () async {
                                final order = OrderService()
                                    .registerAssignedOrder(j);
                                if (await JobActions.reschedule(
                                      context,
                                      order,
                                    ) &&
                                    mounted) {
                                  setState(() {});
                                }
                              },
                              child: const Text('Reschedule'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
