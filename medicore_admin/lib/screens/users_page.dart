import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../widgets/status_chip.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: store.users.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final u = store.users[i];
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.outlineVariant),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.secondary,
                    child: Text(u.name[0],
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text(u.email,
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  StatusChip.info(u.role),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () => store.toggleBlock(u),
                    child: Text(u.blocked ? 'Unblock' : 'Block'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}