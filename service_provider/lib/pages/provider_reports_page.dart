import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/customer_order.dart';
import '../services/provider_report_service.dart';
import '../services/kyc_service.dart';
import '../theme/app_colors.dart';

class ProviderReportsPage extends StatefulWidget {
  const ProviderReportsPage({super.key});
  @override
  State<ProviderReportsPage> createState() => _ProviderReportsPageState();
}

class _ProviderReportsPageState extends State<ProviderReportsPage> {
  DateTimeRange? _range;
  String _type = 'Jobs overview';
  bool _loading = false;
  String? _error;
  List<CustomerOrder>? _report;
  String _provider = '';
  DateTime? _generatedAt;

  String _date(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  String get _period => _range == null
      ? 'All time'
      : '${_date(_range!.start)} – ${_date(_range!.end)}';

  Future<void> _pickPeriod() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final start = await showDatePicker(
      context: context,
      helpText: 'Select report start date',
      initialDate: _range?.start ?? DateTime(today.year, today.month),
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (start == null || !mounted) return;
    final end = await showDatePicker(
      context: context,
      helpText: 'Select report end date',
      initialDate: _range != null && !_range!.end.isBefore(start)
          ? _range!.end
          : start,
      firstDate: start,
      lastDate: today,
    );
    if (end == null || !mounted) return;
    setState(() {
      _range = DateTimeRange(start: start, end: end);
      _report = null;
    });
  }

  void _previousMonth() {
    final anchor = _range?.start ?? DateTime.now();
    setState(() {
      _range = DateTimeRange(
        start: DateTime(anchor.year, anchor.month - 1),
        end: DateTime(anchor.year, anchor.month, 0),
      );
      _report = null;
    });
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
      _report = null;
    });
    try {
      final orders = await ProviderReportService().loadOrders();
      final end = _range == null
          ? null
          : DateTime(_range!.end.year, _range!.end.month, _range!.end.day + 1);
      final result = orders.where((order) {
        if (_type == 'Completed job earnings' &&
            order.status != OrderStatus.completed) {
          return false;
        }
        final date =
            (_type == 'Completed job earnings'
                    ? order.completedAt ?? order.createdAt
                    : order.createdAt)
                .toLocal();
        return _range == null ||
            (!date.isBefore(_range!.start) && date.isBefore(end!));
      }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!mounted) return;
      setState(() {
        _report = result;
        _provider = KycService().data.personal.fullName.trim();
        _generatedAt = DateTime.now();
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not load your report. Check your connection and signed-in account, then try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _copyCsv() async {
    String cell(Object value) {
      var text = value.toString();
      if (RegExp(r'^[=+@\-\t\r]').hasMatch(text)) text = "'$text";
      return '"${text.replaceAll('"', '""')}"';
    }

    final rows = <List<Object>>[
      ['Provider report', _type],
      ['Provider', _provider],
      ['Period', _period],
      ['Generated', _generatedAt!.toIso8601String()],
      [
        'Order ID',
        'Service',
        'Status',
        'Created',
        'Completed',
        'Job amount (LKR)',
      ],
      for (final order in _report!)
        [
          order.id,
          order.serviceType,
          order.status.label,
          _date(order.createdAt.toLocal()),
          order.completedAt == null ? '' : _date(order.completedAt!.toLocal()),
          order.numericAmount.toStringAsFixed(2),
        ],
      ['Completed job total (LKR)', _total.toStringAsFixed(2)],
    ];
    await Clipboard.setData(
      ClipboardData(
        text: rows.map((row) => row.map(cell).join(',')).join('\r\n'),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Report copied as CSV. Paste it into a spreadsheet or save as a .csv file.',
          ),
        ),
      );
    }
  }

  double get _total => _report!
      .where((o) => o.status == OrderStatus.completed)
      .fold(0.0, (sum, o) => sum + o.numericAmount);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF2F7F5),
    appBar: AppBar(
      title: const Text('My Reports'),
      backgroundColor: AppColors.deepEvergreen,
      foregroundColor: Colors.white,
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF008F69), AppColors.deepEvergreen],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.bar_chart_rounded, color: Colors.white, size: 32),
              SizedBox(height: 12),
              Text(
                'Your business, at a glance',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Generate reports for your own service jobs and completed job earnings.',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          initialValue: _type,
          decoration: const InputDecoration(
            labelText: 'Report type',
            border: OutlineInputBorder(),
          ),
          items: ['Jobs overview', 'Completed job earnings']
              .map((type) => DropdownMenuItem(value: type, child: Text(type)))
              .toList(),
          onChanged: _loading
              ? null
              : (value) => setState(() {
                  _type = value!;
                  _report = null;
                }),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.date_range_rounded),
            title: Text(_period),
            subtitle: Text(
              _type == 'Jobs overview'
                  ? 'Filter by job creation date'
                  : 'Completion date; creation date if unavailable',
            ),
            trailing: _range == null
                ? const Icon(Icons.expand_more)
                : IconButton(
                    tooltip: 'All time',
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                            _range = null;
                            _report = null;
                          }),
                    icon: const Icon(Icons.clear),
                  ),
            onTap: _loading ? null : _pickPeriod,
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed:
                _loading ||
                    (_range != null &&
                        _range!.start.year == 2000 &&
                        _range!.start.month == 1)
                ? null
                : _previousMonth,
            icon: const Icon(Icons.chevron_left_rounded),
            label: const Text('Previous month'),
          ),
        ),
        FilledButton.icon(
          onPressed: _loading ? null : _generate,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primaryGreen,
            padding: const EdgeInsets.all(16),
          ),
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.auto_graph_rounded),
          label: Text(_loading ? 'Generating…' : 'Generate Report'),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        if (_report != null) ...[
          const SizedBox(height: 22),
          Text(_type, style: Theme.of(context).textTheme.titleLarge),
          Text(
            '${_provider.isEmpty ? 'My service business' : _provider} • $_period',
          ),
          Text(
            'Generated ${_date(_generatedAt!)}',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _summary('Total jobs', '${_report!.length}'),
                  for (final status in OrderStatus.values)
                    _summary(
                      status.label,
                      '${_report!.where((o) => o.status == status).length}',
                    ),
                  const Divider(),
                  _summary(
                    'Completed job value',
                    'LKR ${_total.toStringAsFixed(2)}',
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Gross job amounts, before fees. This is not a payout or wallet balance.',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          if (_report!.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No jobs found for this report period.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final order in _report!)
            Card(
              child: ListTile(
                title: Text(order.serviceType),
                subtitle: Text(
                  '${order.id} • ${order.status.label}\nCreated ${_date(order.createdAt.toLocal())}',
                ),
                isThreeLine: true,
                trailing: Text('LKR ${order.numericAmount.toStringAsFixed(2)}'),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _copyCsv,
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy Report as CSV'),
          ),
        ],
      ],
    ),
  );

  Widget _summary(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    ),
  );
}
