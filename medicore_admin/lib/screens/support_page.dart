import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../models/admin_models.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/status_chip.dart';

class SupportPage extends StatefulWidget {
  final String globalSearch;
  const SupportPage({super.key, this.globalSearch = ''});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  String _statusFilter = 'All';

  void _openTicketDialog(SupportTicket t) {
    final replyCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${t.id} · ${t.customer}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.subject, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              'Priority: ${t.priority} · Raised on ${t.date}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: replyCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Write an admin response...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              AdminStore.instance.updateTicketStatus(t, 'Resolved');
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${t.id} marked as Resolved')),
              );
            },
            child: const Text('Resolve Ticket'),
          ),
        ],
      ),
    ).then((_) => replyCtrl.dispose());
  }

  Widget _statusChip(String status) => switch (status) {
        'Resolved' => StatusChip.success('Resolved'),
        'Pending' => StatusChip.warning('Pending'),
        _ => StatusChip.danger('Open'),
      };

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final all = store.tickets;
        final openCount = all.where((t) => t.status == 'Open').length;
        final pendingCount = all.where((t) => t.status == 'Pending').length;
        final resolvedCount = all.where((t) => t.status == 'Resolved').length;

        final q = widget.globalSearch.trim().toLowerCase();
        final filtered = all.where((t) {
          final matchQ = q.isEmpty ||
              t.id.toLowerCase().contains(q) ||
              t.customer.toLowerCase().contains(q) ||
              t.subject.toLowerCase().contains(q);
          final matchStatus =
              _statusFilter == 'All' || t.status == _statusFilter;
          return matchQ && matchStatus;
        }).toList();

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'Support & Complaints',
                subtitle:
                    'Resolve customer tickets, missing items, and delivery issues (Demo store).',
              ),
              const SizedBox(height: 16),
              AdminStatsRow(
                children: [
                  AdminStatCard(
                    label: 'Open Tickets',
                    value: '$openCount',
                    tinted: true,
                    icon: Icons.support_agent_rounded,
                  ),
                  AdminStatCard(
                    label: 'Pending Complaints',
                    value: '$pendingCount',
                    icon: Icons.hourglass_bottom_rounded,
                  ),
                  AdminStatCard(
                    label: 'Resolved Tickets',
                    value: '$resolvedCount',
                    icon: Icons.task_alt_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final s in ['All', 'Open', 'Pending', 'Resolved'])
                          ChoiceChip(
                            label: Text(s, style: const TextStyle(fontSize: 12)),
                            selected: _statusFilter == s,
                            selectedColor: AppColors.secondary,
                            onSelected: (_) =>
                                setState(() => _statusFilter = s),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (isWide)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingTextStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                          columns: const [
                            DataColumn(label: Text('Ticket ID')),
                            DataColumn(label: Text('Customer')),
                            DataColumn(label: Text('Subject')),
                            DataColumn(label: Text('Priority')),
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: [
                            for (final t in filtered)
                              DataRow(
                                cells: [
                                  DataCell(Text(t.id,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700))),
                                  DataCell(Text(t.customer)),
                                  DataCell(Text(t.subject)),
                                  DataCell(Text(t.priority)),
                                  DataCell(Text(t.date)),
                                  DataCell(_statusChip(t.status)),
                                  DataCell(
                                    ElevatedButton(
                                      onPressed: () => _openTicketDialog(t),
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 32),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                      ),
                                      child: Text(
                                        t.status == 'Resolved'
                                            ? 'View'
                                            : 'Respond',
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final t in filtered)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: AppColors.outlineVariant),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${t.id} · ${t.priority} Priority',
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textMuted),
                                      ),
                                      _statusChip(t.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(t.subject,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  Text(
                                    '${t.customer} · ${t.date}',
                                    style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12),
                                  ),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: ElevatedButton(
                                      onPressed: () => _openTicketDialog(t),
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 34),
                                      ),
                                      child: Text(t.status == 'Resolved'
                                          ? 'View'
                                          : 'Respond'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
