import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/status_chip.dart';

class UsersPage extends StatefulWidget {
  final String globalSearch;
  const UsersPage({super.key, this.globalSearch = ''});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  String _search = '';
  String _roleFilter = 'All';

  String _formatRole(String role) {
    if (role.isEmpty) return 'Customer';
    return role[0].toUpperCase() + role.substring(1);
  }

  Future<void> _toggleBlock(
    DocumentReference<Map<String, dynamic>> ref,
    bool currentlyBlocked,
  ) async {
    try {
      await ref.update({'blocked': !currentlyBlocked});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentlyBlocked ? 'Account activated' : 'Account blocked',
          ),
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not update user status')),
      );
    }
  }

  void _showProfileDialog(
    String uid,
    Map<String, dynamic> data,
    DocumentReference<Map<String, dynamic>> ref,
  ) {
    final name = (data['name'] as String?) ?? 'User';
    final email = (data['email'] as String?) ?? '';
    final phone = (data['phone'] as String?) ?? '—';
    final role = (data['role'] as String?) ?? 'customer';
    final blocked = data['blocked'] == true;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('UID', uid),
            _row('Email', email),
            _row('Phone', phone),
            _row('Role', _formatRole(role)),
            _row('Status', blocked ? 'Blocked' : 'Active'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _toggleBlock(ref, blocked);
            },
            child: Text(blocked ? 'Activate' : 'Block'),
          ),
          ElevatedButton(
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

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load users: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final activeCount =
            docs.where((d) => d.data()['blocked'] != true).length;
        final blockedCount =
            docs.where((d) => d.data()['blocked'] == true).length;
        final customerCount = docs
            .where((d) => (d.data()['role'] as String? ?? 'customer') == 'customer')
            .length;

        final q = (_search.isNotEmpty ? _search : widget.globalSearch)
            .trim()
            .toLowerCase();

        final filtered = docs.where((d) {
          final data = d.data();
          final name = ((data['name'] as String?) ?? '').toLowerCase();
          final email = ((data['email'] as String?) ?? '').toLowerCase();
          final phone = ((data['phone'] as String?) ?? '').toLowerCase();
          final role = ((data['role'] as String?) ?? 'customer').toLowerCase();

          final matchesQ = q.isEmpty ||
              name.contains(q) ||
              email.contains(q) ||
              phone.contains(q) ||
              d.id.toLowerCase().contains(q);
          final matchesRole =
              _roleFilter == 'All' || role == _roleFilter.toLowerCase();
          return matchesQ && matchesRole;
        }).toList();

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'User Management',
                subtitle:
                    'Monitor customer accounts, partners, and account status (Live Firestore).',
              ),
              const SizedBox(height: 16),
              AdminStatsRow(
                children: [
                  AdminStatCard(
                    label: 'Total Registered Users',
                    value: '${docs.length}',
                    icon: Icons.people_outline_rounded,
                  ),
                  AdminStatCard(
                    label: 'Active Users',
                    value: '$activeCount',
                    tinted: true,
                    icon: Icons.verified_user_outlined,
                  ),
                  AdminStatCard(
                    label: 'Customers',
                    value: '$customerCount',
                    icon: Icons.person_outline_rounded,
                  ),
                  AdminStatCard(
                    label: 'Blocked Accounts',
                    value: '$blockedCount',
                    positiveDelta: false,
                    icon: Icons.block_rounded,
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
                              hintText: 'Search by name, email, or phone...',
                              prefixIcon: Icon(Icons.search_rounded, size: 18),
                            ),
                          ),
                        ),
                        for (final r in [
                          'All',
                          'Customer',
                          'Pharmacy',
                          'Delivery',
                          'Admin',
                        ])
                          ChoiceChip(
                            label: Text(r, style: const TextStyle(fontSize: 12)),
                            selected: _roleFilter == r,
                            selectedColor: AppColors.secondary,
                            onSelected: (_) => setState(() => _roleFilter = r),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'No matching users found',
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
                            DataColumn(label: Text('Customer / User')),
                            DataColumn(label: Text('Email')),
                            DataColumn(label: Text('Phone')),
                            DataColumn(label: Text('Role')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: [
                            for (final doc in filtered)
                              _buildDataRow(doc),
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

  DataRow _buildDataRow(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name = (data['name'] as String?)?.trim();
    final email = (data['email'] as String?) ?? '';
    final phone = (data['phone'] as String?) ?? '—';
    final role = (data['role'] as String?) ?? 'customer';
    final blocked = data['blocked'] == true;
    final displayName = (name != null && name.isNotEmpty) ? name : email;
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';

    return DataRow(
      cells: [
        DataCell(
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.secondary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(displayName,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
        DataCell(Text(email)),
        DataCell(Text(phone)),
        DataCell(StatusChip.info(_formatRole(role))),
        DataCell(
          blocked
              ? StatusChip.danger('Blocked')
              : StatusChip.success('Active'),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: () =>
                    _showProfileDialog(doc.id, data, doc.reference),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text('Profile', style: TextStyle(fontSize: 11.5)),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: () => _toggleBlock(doc.reference, blocked),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      blocked ? AppColors.primary : AppColors.errorBg,
                  foregroundColor: blocked ? Colors.white : AppColors.error,
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: Text(
                  blocked ? 'Activate' : 'Block',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final name = (data['name'] as String?)?.trim();
    final email = (data['email'] as String?) ?? '';
    final phone = (data['phone'] as String?) ?? '';
    final role = (data['role'] as String?) ?? 'customer';
    final blocked = data['blocked'] == true;
    final displayName = (name != null && name.isNotEmpty) ? name : email;
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.secondary,
            child: Text(
              initial,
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
                Text(displayName,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  email,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 11.5),
                ),
                if (phone.isNotEmpty)
                  Text(
                    phone,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 11),
                  ),
                const SizedBox(height: 4),
                StatusChip.info(_formatRole(role)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              blocked
                  ? StatusChip.danger('Blocked')
                  : StatusChip.success('Active'),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () =>
                        _showProfileDialog(doc.id, data, doc.reference),
                    child: const Text('Profile', style: TextStyle(fontSize: 12)),
                  ),
                  TextButton(
                    onPressed: () => _toggleBlock(doc.reference, blocked),
                    child: Text(
                      blocked ? 'Activate' : 'Block',
                      style: TextStyle(
                        fontSize: 12,
                        color: blocked ? AppColors.primary : AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
