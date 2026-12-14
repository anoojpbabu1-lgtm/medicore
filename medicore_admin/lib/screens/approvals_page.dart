import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../models/admin_models.dart';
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
                _ApprovalList(pharmacies: true),
                _ApprovalList(pharmacies: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovalList extends StatelessWidget {
  final bool pharmacies;
  const _ApprovalList({required this.pharmacies});

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items =
            store.approvals.where((a) => a.isPharmacy == pharmacies).toList();

        if (items.isEmpty) {
          return const Center(child: Text('Nothing to review'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _ApprovalCard(items[i]),
        );
      },
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  final ApprovalRequest request;
  const _ApprovalCard(this.request);

  void _decide(BuildContext context, ApprovalStatus status) {
    AdminStore.instance.setApproval(request, status);
    final word = status == ApprovalStatus.approved ? 'Approved' : 'Rejected';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$word ${request.name}')),
    );
  }

  Widget _statusChip() {
    switch (request.status) {
      case ApprovalStatus.pending:
        return StatusChip.warning('Pending');
      case ApprovalStatus.approved:
        return StatusChip.success('Approved');
      case ApprovalStatus.rejected:
        return const StatusChip(
          label: 'Rejected',
          color: AppColors.error,
          background: Color(0xFFFDECEC),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                child: Text(request.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              _statusChip(),
            ],
          ),
          const SizedBox(height: 4),
          Text(request.detail,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.description_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(request.documents,
                    style: const TextStyle(fontSize: 12)),
              ),
              TextButton(
                onPressed: () {
                  // Later: open the uploaded file from Cloudinary / S3
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Document viewer: connect storage later')),
                  );
                },
                child: const Text('View'),
              ),
            ],
          ),
          if (request.status == ApprovalStatus.pending) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        _decide(context, ApprovalStatus.rejected),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44)),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        _decide(context, ApprovalStatus.approved),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44)),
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