import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/status_chip.dart';

class DeliveryPartnersPage extends StatefulWidget {
  final String globalSearch;
  const DeliveryPartnersPage({super.key, this.globalSearch = ''});

  @override
  State<DeliveryPartnersPage> createState() => _DeliveryPartnersPageState();
}

class _DeliveryPartnersPageState extends State<DeliveryPartnersPage> {
  String _search = '';

  Future<void> _decide(
    DocumentReference<Map<String, dynamic>> ref,
    String name,
    String status,
  ) async {
    try {
      await ref.update({'approvalStatus': status});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$name marked as $status')),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not update partner status')),
      );
    }
  }

  Widget _statusChip(String status) {
    switch (status) {
      case 'approved':
        return StatusChip.success('Active');
      case 'rejected':
        return StatusChip.danger('Rejected');
      default:
        return StatusChip.warning('Pending KYC');
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'delivery')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Could not load delivery partners: ${snapshot.error}',
              style: const TextStyle(color: AppColors.error),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final active = docs
            .where((d) => (d.data()['approvalStatus'] as String?) == 'approved')
            .length;
        final pending = docs
            .where((d) =>
                ((d.data()['approvalStatus'] as String?) ?? 'pending') ==
                'pending')
            .length;

        final q = (_search.isNotEmpty ? _search : widget.globalSearch)
            .trim()
            .toLowerCase();
        final filtered = docs.where((d) {
          final data = d.data();
          final name = ((data['name'] as String?) ?? '').toLowerCase();
          final phone = ((data['phone'] as String?) ?? '').toLowerCase();
          final vehicle = ((data['vehicle'] as String?) ?? '').toLowerCase();
          return q.isEmpty ||
              name.contains(q) ||
              phone.contains(q) ||
              vehicle.contains(q);
        }).toList();

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'Delivery Partner Management',
                subtitle:
                    'Manage rider onboarding, KYC verification, availability, and ratings (Live Firestore).',
              ),
              const SizedBox(height: 16),
              AdminStatsRow(
                children: [
                  AdminStatCard(
                    label: 'Total Delivery Partners',
                    value: '${docs.length}',
                    icon: Icons.delivery_dining_rounded,
                  ),
                  AdminStatCard(
                    label: 'Active Partners',
                    value: '$active',
                    tinted: true,
                    icon: Icons.verified_outlined,
                  ),
                  const AdminStatCard(
                    label: 'Currently Delivering',
                    value: '0',
                    delta: 'Live tracking connects later',
                    positiveDelta: false,
                    icon: Icons.route_outlined,
                  ),
                  AdminStatCard(
                    label: 'Pending Verification',
                    value: '$pending',
                    positiveDelta: pending == 0,
                    icon: Icons.pending_actions_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: isWide ? 340 : double.infinity,
                      child: TextField(
                        onChanged: (v) => setState(() => _search = v),
                        decoration: const InputDecoration(
                          hintText: 'Search rider name, phone, or vehicle...',
                          prefixIcon: Icon(Icons.search_rounded, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'No delivery partners registered in Firestore yet',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else if (isWide)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingTextStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                          columns: const [
                            DataColumn(label: Text('Partner Name')),
                            DataColumn(label: Text('Phone')),
                            DataColumn(label: Text('Vehicle')),
                            DataColumn(label: Text('Assigned')),
                            DataColumn(label: Text('Completed')),
                            DataColumn(label: Text('Rating')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: [
                            for (final doc in filtered) _buildRow(doc),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final doc in filtered) _buildMobileCard(doc),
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

  DataRow _buildRow(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final name = (d['name'] as String?) ?? 'Rider';
    final phone = (d['phone'] as String?) ?? '—';
    final vehicle = (d['vehicle'] as String?) ?? 'Two-Wheeler';
    final status = (d['approvalStatus'] as String?) ?? 'pending';

    return DataRow(
      cells: [
        DataCell(Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
        DataCell(Text(phone)),
        DataCell(Text(vehicle)),
        const DataCell(Text('0')),
        const DataCell(Text('0')),
        const DataCell(Text('4.8 ★')),
        DataCell(_statusChip(status)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status == 'pending') ...[
                ElevatedButton(
                  onPressed: () => _decide(doc.reference, name, 'approved'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('Approve', style: TextStyle(fontSize: 11.5)),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  onPressed: () => _decide(doc.reference, name, 'rejected'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('Reject', style: TextStyle(fontSize: 11.5)),
                ),
              ] else
                StatusChip.info('Verified'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final name = (d['name'] as String?) ?? 'Rider';
    final phone = (d['phone'] as String?) ?? '—';
    final vehicle = (d['vehicle'] as String?) ?? 'Two-Wheeler';
    final status = (d['approvalStatus'] as String?) ?? 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.secondary,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'R',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '$vehicle · $phone',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 11.5),
                ),
              ],
            ),
          ),
          if (status == 'pending')
            ElevatedButton(
              onPressed: () => _decide(doc.reference, name, 'approved'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Approve', style: TextStyle(fontSize: 11.5)),
            )
          else
            _statusChip(status),
        ],
      ),
    );
  }
}
