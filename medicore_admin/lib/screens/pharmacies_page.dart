import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/status_chip.dart';

class PharmaciesPage extends StatefulWidget {
  final String globalSearch;
  const PharmaciesPage({super.key, this.globalSearch = ''});

  @override
  State<PharmaciesPage> createState() => _PharmaciesPageState();
}

class _PharmaciesPageState extends State<PharmaciesPage> {
  String _search = '';
  String _statusFilter = 'All';

  Future<void> _decide(
    DocumentReference<Map<String, dynamic>> ref,
    String name,
    String status,
  ) async {
    try {
      await ref.update({'approvalStatus': status});
      if (!mounted) return;
      final word = status == 'approved' ? 'Approved' : 'Rejected';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$word $name')),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not update pharmacy status')),
      );
    }
  }

  void _showDetails(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final name = (d['name'] as String?) ?? 'Pharmacy';
    final status = (d['approvalStatus'] as String?) ?? 'pending';

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('Owner', (d['ownerName'] as String?) ?? '—'),
            _row('Email', (d['email'] as String?) ?? '—'),
            _row('Phone', (d['phone'] as String?) ?? '—'),
            _row('Licence', (d['licenceNumber'] as String?) ?? '—'),
            _row('Location', (d['address'] as String?) ?? '—'),
            _row('Status', status.toUpperCase()),
          ],
        ),
        actions: [
          if (status != 'rejected')
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _decide(doc.reference, name, 'rejected');
              },
              child: const Text('Reject', style: TextStyle(color: AppColors.error)),
            ),
          if (status != 'approved')
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _decide(doc.reference, name, 'approved');
              },
              child: const Text('Approve'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k,
                style:
                    const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(width: 12),
            Flexible(
              child: Text(v,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 12.5)),
            ),
          ],
        ),
      );

  Widget _statusChip(String status) {
    switch (status) {
      case 'approved':
        return StatusChip.success('Verified');
      case 'rejected':
        return StatusChip.danger('Rejected');
      default:
        return StatusChip.warning('Pending');
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'pharmacy')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Could not load pharmacies: ${snapshot.error}',
              style: const TextStyle(color: AppColors.error),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final approvedCount = docs
            .where((d) => (d.data()['approvalStatus'] as String?) == 'approved')
            .length;
        final pendingCount = docs
            .where((d) =>
                ((d.data()['approvalStatus'] as String?) ?? 'pending') ==
                'pending')
            .length;
        final rejectedCount = docs
            .where((d) => (d.data()['approvalStatus'] as String?) == 'rejected')
            .length;

        final q = (_search.isNotEmpty ? _search : widget.globalSearch)
            .trim()
            .toLowerCase();
        final filtered = docs.where((d) {
          final data = d.data();
          final name = ((data['name'] as String?) ?? '').toLowerCase();
          final owner = ((data['ownerName'] as String?) ?? '').toLowerCase();
          final address = ((data['address'] as String?) ?? '').toLowerCase();
          final licence =
              ((data['licenceNumber'] as String?) ?? '').toLowerCase();
          final status = ((data['approvalStatus'] as String?) ?? 'pending');

          final matchesQ = q.isEmpty ||
              name.contains(q) ||
              owner.contains(q) ||
              address.contains(q) ||
              licence.contains(q);
          final matchesStatus = _statusFilter == 'All' ||
              status == _statusFilter.toLowerCase();
          return matchesQ && matchesStatus;
        }).toList();

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'Pharmacy Management',
                subtitle:
                    'Verify drug licences, approve partner pharmacies, and monitor store status (Live Firestore).',
              ),
              const SizedBox(height: 16),
              AdminStatsRow(
                children: [
                  AdminStatCard(
                    label: 'Total Pharmacies',
                    value: '${docs.length}',
                    icon: Icons.storefront_rounded,
                  ),
                  AdminStatCard(
                    label: 'Active Pharmacies',
                    value: '$approvedCount',
                    tinted: true,
                    icon: Icons.verified_rounded,
                  ),
                  AdminStatCard(
                    label: 'Pending Approvals',
                    value: '$pendingCount',
                    positiveDelta: pendingCount == 0,
                    icon: Icons.pending_actions_rounded,
                  ),
                  AdminStatCard(
                    label: 'Rejected Applications',
                    value: '$rejectedCount',
                    positiveDelta: false,
                    icon: Icons.cancel_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: isWide ? 320 : double.infinity,
                          child: TextField(
                            onChanged: (v) => setState(() => _search = v),
                            decoration: const InputDecoration(
                              hintText: 'Search pharmacy, owner, or licence...',
                              prefixIcon: Icon(Icons.search_rounded, size: 18),
                            ),
                          ),
                        ),
                        for (final s in [
                          'All',
                          'Pending',
                          'Approved',
                          'Rejected',
                        ])
                          ChoiceChip(
                            label: Text(s, style: const TextStyle(fontSize: 12)),
                            selected: _statusFilter == s,
                            selectedColor: AppColors.secondary,
                            onSelected: (_) => setState(() => _statusFilter = s),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'No pharmacy applications found',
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
                            DataColumn(label: Text('Pharmacy Name')),
                            DataColumn(label: Text('Owner')),
                            DataColumn(label: Text('Email / Phone')),
                            DataColumn(label: Text('Location')),
                            DataColumn(label: Text('Licence')),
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
    final name = (d['name'] as String?) ?? 'Unnamed Pharmacy';
    final owner = (d['ownerName'] as String?) ?? '—';
    final email = (d['email'] as String?) ?? '';
    final phone = (d['phone'] as String?) ?? '';
    final address = (d['address'] as String?) ?? '—';
    final licence = (d['licenceNumber'] as String?) ?? '—';
    final status = (d['approvalStatus'] as String?) ?? 'pending';

    return DataRow(
      cells: [
        DataCell(Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
        DataCell(Text(owner)),
        DataCell(Text('$email\n$phone', style: const TextStyle(fontSize: 12))),
        DataCell(Text(address)),
        DataCell(Text(licence)),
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
                OutlinedButton(
                  onPressed: () => _showDetails(doc),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('View Details',
                      style: TextStyle(fontSize: 11.5)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final name = (d['name'] as String?) ?? 'Unnamed Pharmacy';
    final owner = (d['ownerName'] as String?) ?? '—';
    final licence = (d['licenceNumber'] as String?) ?? '';
    final address = (d['address'] as String?) ?? '';
    final status = (d['approvalStatus'] as String?) ?? 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
              ),
              _statusChip(status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$owner${licence.isNotEmpty ? ' · Licence $licence' : ''}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          if (address.isNotEmpty)
            Text(
              address,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
            ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (status == 'pending') ...[
                OutlinedButton(
                  onPressed: () => _decide(doc.reference, name, 'rejected'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Reject'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _decide(doc.reference, name, 'approved'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Approve'),
                ),
              ] else
                OutlinedButton(
                  onPressed: () => _showDetails(doc),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('View Details'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
