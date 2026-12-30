import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/pharmacy_order_model.dart';
import '../services/pharmacy_service.dart';

class PreparingOrdersPage extends StatefulWidget {
  final PharmacyProfile profile;
  final List<PharmacyOrderRecord> orders;
  final void Function(PharmacyOrderRecord order) onOpenConnectAgent;

  const PreparingOrdersPage({
    super.key,
    required this.profile,
    required this.orders,
    required this.onOpenConnectAgent,
  });

  @override
  State<PreparingOrdersPage> createState() => _PreparingOrdersPageState();
}

class _PreparingOrdersPageState extends State<PreparingOrdersPage> {
  final Map<String, Map<String, bool>> _localChecklists = {};
  final Map<String, bool> _localSealChecks = {};
  final Set<String> _busyOrders = {};

  Map<String, bool> _checklistFor(PharmacyOrderRecord order) {
    return _localChecklists.putIfAbsent(order.id, () {
      final map = <String, bool>{};
      for (var i = 0; i < order.items.length; i++) {
        final key = '${order.items[i].medicineId}_$i';
        map[key] = order.preparationChecklist[key] ?? false;
      }
      return map;
    });
  }

  bool _sealFor(PharmacyOrderRecord order) {
    return _localSealChecks.putIfAbsent(
      order.id,
      () => order.sealAndInvoiceChecked,
    );
  }

  bool _isChecklistComplete(PharmacyOrderRecord order) {
    final map = _checklistFor(order);
    final allItemsChecked = order.items.isEmpty ||
        List.generate(order.items.length, (i) {
          final key = '${order.items[i].medicineId}_$i';
          return map[key] == true;
        }).every((v) => v);
    return allItemsChecked && _sealFor(order);
  }

  Future<void> _saveChecklist(PharmacyOrderRecord order) async {
    try {
      await PharmacyService.instance.updatePreparationChecklist(
        orderId: order.id,
        checklist: _checklistFor(order),
        sealAndInvoiceChecked: _sealFor(order),
      );
    } catch (_) {
      // Non-fatal; local state stays responsive.
    }
  }

  Future<void> _markReadyForPickup(PharmacyOrderRecord order) async {
    if (!_isChecklistComplete(order)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Complete all medicine checks and tamper-evident seal verification first.',
          ),
        ),
      );
      return;
    }

    setState(() => _busyOrders.add(order.id));
    try {
      await PharmacyService.instance.updatePreparationChecklist(
        orderId: order.id,
        checklist: _checklistFor(order),
        sealAndInvoiceChecked: _sealFor(order),
      );
      await PharmacyService.instance.markReadyForPickup(order);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${order.id} marked Ready for Pickup')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update order: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyOrders.remove(order.id));
    }
  }

  Future<void> _markUnavailable(
    PharmacyOrderRecord order,
    PharmacyOrderItem item,
  ) async {
    try {
      await PharmacyService.instance.markMedicineUnavailable(
        order: order,
        medicineName: item.medicineName,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.medicineName} flagged unavailable; customer notified.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to flag item: $e')),
      );
    }
  }

  Future<void> _callPhone(String phone) async {
    if (phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePacking = widget.orders
        .where((o) => o.isPreparing || o.isReadyForPickup)
        .toList();
    final queued = widget.orders.where((o) => o.isNew).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text(
          'Preparing Orders',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${activePacking.length} active orders being packed',
          style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 14),

        if (activePacking.isEmpty)
          MediCard(
            padding: const EdgeInsets.all(24),
            child: const Column(
              children: [
                Icon(Icons.inventory_2_outlined,
                    size: 40, color: AppColors.primary),
                SizedBox(height: 10),
                Text(
                  'No orders in preparation',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Accept an incoming order to start medicine packing.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
                ),
              ],
            ),
          )
        else
          for (final order in activePacking) ...[
            _buildPackingCard(order),
            const SizedBox(height: 12),
          ],

        if (queued.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text(
            'Queued to Pack',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          for (final order in queued) ...[
            MediCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '#${order.id}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge.purple('Queued to Pack'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.customerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          order.itemsSummary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₹${order.total.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  Widget _buildPackingCard(PharmacyOrderRecord order) {
    final checklist = _checklistFor(order);
    final sealChecked = _sealFor(order);
    final complete = _isChecklistComplete(order);
    final busy = _busyOrders.contains(order.id);

    return MediCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${order.id}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(width: 8),
              order.isReadyForPickup
                  ? StatusBadge.success('Ready for Pickup')
                  : StatusBadge.purple('Packing'),
              const Spacer(),
              Text(
                '₹${order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            order.customerName,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          Text(
            '${order.items.length} items · Payment: ${order.paymentMethod} (${order.paymentStatus})',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
          const Divider(height: 20),

          // Medicine checklist
          for (var i = 0; i < order.items.length; i++) ...[
            Builder(builder: (context) {
              final item = order.items[i];
              final key = '${item.medicineId}_$i';
              final checked = checklist[key] == true;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Checkbox(
                      value: checked,
                      activeColor: AppColors.primary,
                      onChanged: order.isReadyForPickup
                          ? null
                          : (val) {
                              setState(() => checklist[key] = val == true);
                              _saveChecklist(order);
                            },
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.displayLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryText,
                            ),
                          ),
                          Text(
                            '₹${(item.unitPrice * item.quantity).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!order.isReadyForPickup)
                      TextButton(
                        onPressed: () => _markUnavailable(order, item),
                        child: const Text(
                          'Unavailable',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],

          // Tamper-evident seal checkbox
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.primary,
            value: sealChecked,
            onChanged: order.isReadyForPickup
                ? null
                : (val) {
                    setState(() => _localSealChecks[order.id] = val == true);
                    _saveChecklist(order);
                  },
            title: const Text(
              'Tamper-evident seal & printed invoice attached',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryText,
              ),
            ),
          ),

          const SizedBox(height: 8),

          if (!order.isReadyForPickup)
            ElevatedButton(
              onPressed:
                  busy || !complete ? null : () => _markReadyForPickup(order),
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Text('Mark Ready for Pickup'),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.lightPurple.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lightPurpleBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Assigned Delivery Agent',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      if (order.handoverOtp != null)
                        StatusBadge.purple('OTP: ${order.handoverOtp}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (order.hasAssignedAgent)
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.lightPurple,
                          child: Text(
                            order.deliveryPartnerName[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                order.deliveryPartnerName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                order.deliveryStatus ?? 'Assigned',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (order.deliveryPartnerPhone.isNotEmpty)
                          IconButton(
                            onPressed: () =>
                                _callPhone(order.deliveryPartnerPhone),
                            icon: const Icon(
                              Icons.call_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                      ],
                    )
                  else
                    const Text(
                      'No delivery partner assigned yet.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => widget.onOpenConnectAgent(order),
                      icon: const Icon(Icons.two_wheeler_rounded, size: 17),
                      label: Text(
                        order.hasAssignedAgent
                            ? 'Open Agent Coordination'
                            : 'Connect Delivery Agent',
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
