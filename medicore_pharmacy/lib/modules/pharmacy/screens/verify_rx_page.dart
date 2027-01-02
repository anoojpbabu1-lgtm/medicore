import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/rx_fullscreen_viewer.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/pharmacy_order_model.dart';
import '../services/pharmacy_service.dart';

class VerifyRxPage extends StatefulWidget {
  final PharmacyProfile profile;
  final List<PharmacyOrderRecord> orders;
  final PharmacyOrderRecord? selectedOrder;

  const VerifyRxPage({
    super.key,
    required this.profile,
    required this.orders,
    this.selectedOrder,
  });

  @override
  State<VerifyRxPage> createState() => _VerifyRxPageState();
}

class _VerifyRxPageState extends State<VerifyRxPage> {
  String? _selectedOrderId;
  final Map<String, Set<int>> _checkedItemsByOrder = {};
  final Set<String> _doctorVerifiedOrders = {};
  bool _submitting = false;

  @override
  void didUpdateWidget(covariant VerifyRxPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedOrder != null &&
        widget.selectedOrder!.id != oldWidget.selectedOrder?.id) {
      _selectedOrderId = widget.selectedOrder!.id;
    }
  }

  List<PharmacyOrderRecord> get _rxOrders => widget.orders
      .where((o) => o.needsRx && !o.isCancelled)
      .toList();

  PharmacyOrderRecord? _resolveActiveOrder(List<PharmacyOrderRecord> rxOrders) {
    if (rxOrders.isEmpty) return null;
    if (_selectedOrderId != null) {
      for (final o in rxOrders) {
        if (o.id == _selectedOrderId) return o;
      }
    }
    if (widget.selectedOrder != null) {
      for (final o in rxOrders) {
        if (o.id == widget.selectedOrder!.id) return o;
      }
    }
    return rxOrders.firstWhere(
      (o) => !o.isRxVerified,
      orElse: () => rxOrders.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rxOrders = _rxOrders;
    final activeOrder = _resolveActiveOrder(rxOrders);

    if (activeOrder == null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Cross-Verify Rx',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'No prescriptions pending verification',
            style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          _StandalonePrescriptionsSection(
            pharmacyUid: widget.profile.uid,
            buildImage: _buildRxImageWidget,
          ),
          const SizedBox(height: 16),
          MediCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.lightPurple,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.verified_outlined,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'All prescriptions verified',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Orders with uploaded prescriptions will appear here for pharmacist review.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final checkedIndices =
        _checkedItemsByOrder.putIfAbsent(activeOrder.id, () => <int>{});
    final doctorChecked = _doctorVerifiedOrders.contains(activeOrder.id);
    final allItemsChecked =
        checkedIndices.length >= activeOrder.items.length && doctorChecked;

    final statusBadge = switch (activeOrder.rxStatus) {
      'approved' => StatusBadge.success('Approved'),
      'rejected' => StatusBadge.error('Rejected'),
      'reupload_requested' => StatusBadge.warning('Re-upload Requested'),
      _ => StatusBadge.warning('Pending Review'),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Header
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cross-Verify Rx',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  Text(
                    'Order #${activeOrder.id} · ${activeOrder.customerName}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            if (rxOrders.length > 1)
              DropdownButton<String>(
                value: activeOrder.id,
                underline: const SizedBox.shrink(),
                items: rxOrders
                    .map(
                      (o) => DropdownMenuItem(
                        value: o.id,
                        child: Text(
                          '#${o.id}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedOrderId = val);
                },
              ),
          ],
        ),
        const SizedBox(height: 14),

        // Uploaded Prescription Card
        MediCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Uploaded Prescription',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  statusBadge,
                ],
              ),
              const SizedBox(height: 10),
              // Prescription Image Preview from Firebase Storage
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 180,
                      width: double.infinity,
                      color: AppColors.background,
                      child: activeOrder.rxImageUrl != null &&
                              activeOrder.rxImageUrl!.isNotEmpty
                          ? _buildRxImageWidget(
                              activeOrder.rxImageUrl!,
                              fit: BoxFit.cover,
                              fallback: () => _rxPlaceholder(activeOrder),
                            )
                          : _rxPlaceholder(activeOrder),
                    ),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        backgroundColor: AppColors.primaryText.withValues(alpha: 0.8),
                      ),
                      onPressed: () => _inspectRxDialog(activeOrder),
                      icon: const Icon(Icons.zoom_in_rounded, size: 16),
                      label: const Text('Inspect Rx', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      activeOrder.rxDoctorName != null &&
                              activeOrder.rxDoctorName!.isNotEmpty
                          ? '${activeOrder.rxDoctorName}${activeOrder.rxRegNumber != null ? ' · ${activeOrder.rxRegNumber}' : ''}'
                          : 'Rx ID: ${activeOrder.attachedPrescriptionId ?? activeOrder.id}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                  Text(
                    'Uploaded: ${activeOrder.placedAtLabel}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
              if (activeOrder.customerPhone.isNotEmpty ||
                  activeOrder.deliveryAddress.isNotEmpty) ...[
                const Divider(height: 18),
                Text(
                  'Patient: ${activeOrder.customerName}${activeOrder.customerPhone.isNotEmpty ? ' · ${activeOrder.customerPhone}' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Cross-Verify Items Card
        MediCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Cross-Verify Items',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  StatusBadge.purple('${activeOrder.items.length} Medicines'),
                ],
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < activeOrder.items.length; i++) ...[
                _VerifyCheckRow(
                  title:
                      '${activeOrder.items[i].medicineName} ${activeOrder.items[i].strength}'.trim(),
                  subtitle: 'Qty: ${activeOrder.items[i].quantity} · Verify dosage & strength on Rx',
                  trailing: '₹${(activeOrder.items[i].unitPrice * activeOrder.items[i].quantity).toStringAsFixed(0)}',
                  checked: checkedIndices.contains(i),
                  onChanged: (val) {
                    setState(() {
                      if (val) {
                        checkedIndices.add(i);
                      } else {
                        checkedIndices.remove(i);
                      }
                    });
                  },
                ),
                const SizedBox(height: 8),
              ],
              _VerifyCheckRow(
                title: 'Doctor Signature & Valid Date',
                subtitle: 'Issued within valid period · Patient name matches',
                checked: doctorChecked,
                onChanged: (val) {
                  setState(() {
                    if (val) {
                      _doctorVerifiedOrders.add(activeOrder.id);
                    } else {
                      _doctorVerifiedOrders.remove(activeOrder.id);
                    }
                  });
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Actions: Reject / Request New Rx / Approve & Accept
        if (!activeOrder.isRxVerified) ...[
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.errorBg,
                    foregroundColor: AppColors.error,
                  ),
                  onPressed: _submitting
                      ? null
                      : () => _handleDecision(activeOrder, 'rejected'),
                  child: const Text('Reject Rx'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submitting || !allItemsChecked
                      ? null
                      : () => _handleDecision(activeOrder, 'approved'),
                  child: const Text('Approve & Accept'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _submitting
                ? null
                : () => _handleDecision(activeOrder, 'reupload_requested'),
            icon: const Icon(Icons.upload_file_outlined, size: 18),
            label: const Text('Request New Prescription'),
          ),
          if (!allItemsChecked)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Check all requested medicines and doctor signature to enable Approve & Accept.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: AppColors.secondaryText),
              ),
            ),
        ] else
          MediCard(
            color: AppColors.successBg,
            borderColor: AppColors.success.withValues(alpha: 0.3),
            padding: const EdgeInsets.all(14),
            child: const Row(
              children: [
                Icon(Icons.verified_rounded, color: AppColors.success),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Prescription approved and saved. Proceed to Preparing Orders.',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        _StandalonePrescriptionsSection(
          pharmacyUid: widget.profile.uid,
          buildImage: _buildRxImageWidget,
        ),
      ],
    );
  }

  Widget _rxPlaceholder(PharmacyOrderRecord order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.description_rounded,
              size: 42, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            'Rx Attachment (${order.attachedPrescriptionId ?? order.id})',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap Inspect Rx to review full prescription details',
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }

  void _inspectRxDialog(PharmacyOrderRecord order) {
    final url = order.rxImageUrl;
    if (url != null && url.isNotEmpty) {
      openRxFullScreenViewer(
        context,
        title: 'Prescription · #${order.id}',
        subtitle:
            '${order.customerName} • ${order.rxDoctorName ?? 'Uploaded Rx'}',
        imageUrl: url,
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Prescription · #${order.id}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 420,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: order.rxImageUrl != null && order.rxImageUrl!.isNotEmpty
                    ? InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 5.0,
                        child: _buildRxImageWidget(
                          order.rxImageUrl!,
                          fit: BoxFit.contain,
                          fallback: () => _rxPlaceholder(order),
                        ),
                      )
                    : _rxPlaceholder(order),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRxImageWidget(
    String url, {
    BoxFit fit = BoxFit.cover,
    required Widget Function() fallback,
  }) =>
      buildRxImageWidget(url, fit: fit, fallback: fallback);

  Future<void> _handleDecision(
    PharmacyOrderRecord order,
    String decision,
  ) async {
    String? reason;
    if (decision == 'rejected' || decision == 'reupload_requested') {
      final ctrl = TextEditingController(
        text: decision == 'rejected'
            ? 'Prescription expired or invalid'
            : 'Image is blurry; please upload a clear photo',
      );
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            decision == 'rejected'
                ? 'Reject Prescription'
                : 'Request New Prescription',
          ),
          content: TextField(
            controller: ctrl,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'Enter reason for customer...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      );
      reason = ctrl.text.trim();
      ctrl.dispose();
      if (ok != true) return;
    }

    setState(() => _submitting = true);
    try {
      await PharmacyService.instance.verifyPrescription(
        order: order,
        pharmacyUid: widget.profile.uid,
        decision: decision,
        reason: reason,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Prescription $decision for #${order.id}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save verification: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _VerifyCheckRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? trailing;
  final bool checked;
  final ValueChanged<bool> onChanged;

  const _VerifyCheckRow({
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.checked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!checked),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: checked ? AppColors.lightPurple.withValues(alpha: 0.45) : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: checked ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              checked ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              color: checked ? AppColors.primary : AppColors.secondaryText,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryText,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StandalonePrescriptionsSection extends StatelessWidget {
  const _StandalonePrescriptionsSection({
    required this.pharmacyUid,
    required this.buildImage,
  });

  final String pharmacyUid;
  final Widget Function(
    String url, {
    BoxFit fit,
    required Widget Function() fallback,
  }) buildImage;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('prescriptions')
          .where('pharmacyId', isEqualTo: pharmacyUid)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        if (docs.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Direct Customer Prescriptions',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            for (final doc in docs) ...[
              Builder(
                builder: (ctx) {
                  final d = doc.data();
                  final rxId = (d['id'] as String?) ?? doc.id;
                  final customerName =
                      (d['customerName'] as String?) ?? 'Customer';
                  final doctorName =
                      (d['doctorName'] as String?) ?? 'Doctor';
                  final notes = (d['notes'] as String?) ?? '';
                  final rxImageUrl = (d['rxImageUrl'] as String?) ?? '';
                  final status = (d['status'] as String?) ?? 'pending';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MediCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$rxId · $customerName',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ),
                              if (status == 'approved')
                                StatusBadge.success('Approved')
                              else if (status == 'rejected')
                                StatusBadge.error('Rejected')
                              else
                                StatusBadge.warning('Pending'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Doctor: $doctorName${notes.isNotEmpty ? ' • $notes' : ''}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          if (rxImageUrl.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: () => openRxFullScreenViewer(
                                ctx,
                                title: 'Prescription · $rxId',
                                subtitle: '$customerName • $doctorName',
                                imageUrl: rxImageUrl,
                              ),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: SizedBox(
                                      height: 180,
                                      width: double.infinity,
                                      child: buildImage(
                                        rxImageUrl,
                                        fit: BoxFit.cover,
                                        fallback: () => const Center(
                                          child: Text('Could not load Rx image'),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 8,
                                    bottom: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryText
                                            .withValues(alpha: 0.8),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.zoom_in_rounded,
                                            size: 15,
                                            color: AppColors.white,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Tap to Zoom',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (status == 'pending') ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                      side: const BorderSide(
                                        color: AppColors.error,
                                      ),
                                    ),
                                    onPressed: () => doc.reference.update({
                                      'status': 'rejected',
                                      'reviewedAt':
                                          FieldValue.serverTimestamp(),
                                    }),
                                    child: const Text('Reject'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => doc.reference.update({
                                      'status': 'approved',
                                      'reviewedAt':
                                          FieldValue.serverTimestamp(),
                                    }),
                                    child: const Text('Approve Rx'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}
