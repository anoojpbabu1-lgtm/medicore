import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/status_chip.dart';

class ApprovalsPage extends StatelessWidget {
  const ApprovalsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Pharmacies'),
              Tab(text: 'Delivery partners'),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _ApprovalList(roles: ['pharmacy']),
                _ApprovalList(roles: ['delivery_partner', 'delivery']),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovalList extends StatelessWidget {
  final List<String> roles;
  const _ApprovalList({required this.roles});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('role', whereIn: roles)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load approvals: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('Nothing to review'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _ApprovalCard(doc: docs[i]),
        );
      },
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _ApprovalCard({required this.doc});

  Future<void> _decide(BuildContext context, String status) async {
    final name = (doc.data()['name'] as String?) ?? 'Partner';
    try {
      await doc.reference.update({'approvalStatus': status});
      if (!context.mounted) return;
      final word = status == 'approved' ? 'Approved' : 'Rejected';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$word $name')),
      );
    } on FirebaseException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not update status')),
      );
    }
  }

  Widget _statusChip(String status) {
    switch (status) {
      case 'approved':
        return StatusChip.success('Approved');
      case 'rejected':
        return const StatusChip(
          label: 'Rejected',
          color: AppColors.error,
          background: Color(0xFFFDECEC),
        );
      default:
        return StatusChip.warning('Pending');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final name = (data['name'] as String?) ?? 'Unnamed Partner';
    final email = (data['email'] as String?) ?? '';
    final phone = (data['phone'] as String?) ?? '';
    final licence = (data['licenceNumber'] as String?) ?? '';
    final address = (data['address'] as String?) ?? '';
    final status = (data['approvalStatus'] as String?) ?? 'pending';

    final detailParts = [
      if (licence.isNotEmpty) 'Licence $licence',
      if (address.isNotEmpty) address,
      if (phone.isNotEmpty) phone,
    ];
    final detail =
        detailParts.isNotEmpty ? detailParts.join(' · ') : email;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              _statusChip(status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              email,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
          if (status == 'pending') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _decide(context, 'rejected'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _decide(context, 'approved'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
