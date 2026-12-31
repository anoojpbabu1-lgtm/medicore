import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/app_colors.dart';
import '../../../services/face_verification_service.dart';
import '../../../widgets/live_camera_capture.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/delivery_models.dart';
import '../services/delivery_service.dart';
import 'route_navigation_screen.dart';

class ActiveDeliveryScreen extends StatefulWidget {
  final String orderId;
  final DeliveryPartnerProfile profile;

  const ActiveDeliveryScreen({
    super.key,
    required this.orderId,
    required this.profile,
  });

  @override
  State<ActiveDeliveryScreen> createState() => _ActiveDeliveryScreenState();
}

class _ActiveDeliveryScreenState extends State<ActiveDeliveryScreen> {
  bool _updating = false;
  final TextEditingController _chatCtrl = TextEditingController();

  @override
  void dispose() {
    _chatCtrl.dispose();
    super.dispose();
  }

  static const _stages = [
    (key: 'accepted', title: 'Order Accepted'),
    (key: 'arrived_pharmacy', title: 'Arrived at Pharmacy'),
    (key: 'picked_up', title: 'Medicines Picked Up'),
    (key: 'out_for_delivery', title: 'Out for Delivery'),
    (key: 'reached_customer', title: 'Reached Customer'),
    (key: 'delivered', title: 'Delivery Completed'),
  ];

  int _currentStageIndex(DeliveryOrderRecord order) {
    final idx = _stages.indexWhere((s) => s.key == order.deliveryStatus);
    return idx < 0 ? 0 : idx;
  }

  String _nextStageKey(DeliveryOrderRecord order) {
    final idx = _currentStageIndex(order);
    if (idx + 1 >= _stages.length) return 'delivered';
    return _stages[idx + 1].key;
  }

  String _nextActionLabel(DeliveryOrderRecord order) {
    return switch (order.deliveryStatus) {
      'accepted' => 'Arrived at Pharmacy',
      'arrived_pharmacy' => 'Confirm Pickup (OTP)',
      'picked_up' => 'Start Delivery',
      'out_for_delivery' => "I've Reached Customer",
      'reached_customer' => 'Confirm Delivery (OTP)',
      _ => 'Completed',
    };
  }

  Future<void> _callPhone(String phone) async {
    if (phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _advanceStage(DeliveryOrderRecord order) async {
    final nextKey = _nextStageKey(order);
    String? otpInput;

    if (nextKey == 'picked_up') {
      final verifiedFace = await _verifyFaceBeforePickup();
      if (!verifiedFace || !mounted) return;
    }

    if (nextKey == 'picked_up' &&
        order.handoverOtp != null &&
        order.handoverOtp!.isNotEmpty) {
      final ctrl = TextEditingController();
      final submitted = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Pickup OTP'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the 4-digit pickup OTP from the pharmacy to confirm pickup:',
                style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(hintText: '4-digit OTP'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Verify & Pickup'),
            ),
          ],
        ),
      );
      ctrl.dispose();
      if (submitted == null) return;
      otpInput = submitted;
    } else if (nextKey == 'delivered' &&
        order.deliveryOtp != null &&
        order.deliveryOtp!.isNotEmpty) {
      final ctrl = TextEditingController();
      final submitted = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Delivery OTP'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the 4-digit delivery OTP from the customer to complete delivery:',
                style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(hintText: '4-digit OTP'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('Verify & Complete'),
            ),
          ],
        ),
      );
      ctrl.dispose();
      if (submitted == null) return;
      otpInput = submitted;
    }

    setState(() => _updating = true);
    try {
      await DeliveryService.instance.advanceDeliveryStage(
        order: order,
        profile: widget.profile,
        nextStage: nextKey,
        otpInput: otpInput,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextKey == 'delivered'
                ? 'Delivery #${order.id} completed!'
                : 'Status updated to $nextKey',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<bool> _verifyFaceBeforePickup() async {
    final refEmbedding = await FaceVerificationService.instance
        .fetchPartnerEmbedding(widget.profile.uid);
    if (refEmbedding == null) {
      if (!mounted) return false;
      final proceedWithoutFace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Face ID Not Registered'),
          content: const Text(
            'Register your Face ID in Profile to enable ML identity verification at pickup, or continue with Pickup OTP.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Continue with OTP'),
            ),
          ],
        ),
      );
      return proceedWithoutFace == true;
    }

    if (!mounted) return false;
    final takeSelfie = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Face Verification Required'),
        content: const Text(
          'Take a live selfie to verify your identity before picking up this order from the pharmacy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.camera_alt_rounded, size: 18),
            label: const Text('Open Camera'),
          ),
        ],
      ),
    );
    if (takeSelfie != true) return false;

    if (!mounted) return false;
    final bytes = await captureLiveSelfie(context);
    if (bytes == null || !mounted) return false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text('Verifying face with ML model...')),
          ],
        ),
      ),
    );

    try {
      final result = await FaceVerificationService.instance.verifyFace(
        imageBytes: bytes,
        filename: 'pickup_selfie.jpg',
        referenceEmbedding: refEmbedding,
      );
      if (!mounted) return false;
      Navigator.of(context, rootNavigator: true).pop();

      if (!result.verified) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result.message} (Match: ${result.confidencePercent.toStringAsFixed(1)}%)',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return false;
      }

      await FirebaseFirestore.instance
          .collection('orders')
          .doc(widget.orderId)
          .update({
        'pickupFaceVerified': true,
        'pickupFaceConfidence': result.confidencePercent,
        'pickupFaceVerifiedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Face verified (${result.confidencePercent.toStringAsFixed(1)}% match)!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      return true;
    } catch (e) {
      if (!mounted) return false;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Face verification error: $e'),
          backgroundColor: AppColors.error,
        ),
      );
      return false;
    }
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('id', isEqualTo: widget.orderId)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Active Delivery')),
            body: const Center(child: Text('Order not found.')),
          );
        }

        final order = DeliveryOrderRecord.fromDoc(docs.first);
        final currentIdx = _currentStageIndex(order);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Active Delivery',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                Text(
                  '#${order.id}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              // Warning Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shield_outlined,
                        color: AppColors.warning, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Handle medicines carefully. Keep cold-chain pack upright and sealed until OTP handover.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Customer & Pharmacy Info Card
              MediCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Customer',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              Text(
                                order.customerName,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (order.deliveryAddress.isNotEmpty)
                                Text(
                                  order.deliveryAddress,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () => _callPhone(order.customerPhone),
                          icon: const Icon(Icons.call_outlined, size: 15),
                          label: const Text('Call'),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pharmacy',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              Text(
                                order.pharmacyName,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '₹${order.deliveryFee.toStringAsFixed(0)} · ${order.paymentMethod} ${order.paymentStatus}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            if (order.pharmacyPhone.isNotEmpty)
                              GestureDetector(
                                onTap: () => _callPhone(order.pharmacyPhone),
                                child: const Text(
                                  'Call Pharmacy',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 6-Stage Delivery Progress Tracker
              MediCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Delivery Progress',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < _stages.length; i++) ...[
                      Builder(builder: (context) {
                        final st = _stages[i];
                        final done = i <= currentIdx &&
                            (order.isCompleted || i < currentIdx);
                        final active = !order.isCompleted && i == currentIdx;
                        final ts = order.stageTimestamps[st.key];
                        final timeLabel = ts != null
                            ? _formatTime(ts)
                            : (active
                                ? 'In Progress'
                                : (st.key == 'delivered' &&
                                        order.handoverOtp != null
                                    ? 'OTP Req.'
                                    : 'Pending'));

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: done
                                      ? AppColors.success
                                      : (active
                                          ? AppColors.primary
                                          : AppColors.background),
                                  border: Border.all(
                                    color: done
                                        ? AppColors.success
                                        : (active
                                            ? AppColors.primary
                                            : AppColors.border),
                                  ),
                                ),
                                child: Icon(
                                  done
                                      ? Icons.check_rounded
                                      : (active
                                          ? Icons.local_shipping_rounded
                                          : Icons.circle_outlined),
                                  size: 14,
                                  color: done || active
                                      ? AppColors.white
                                      : AppColors.secondaryText,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  st.title,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: (done || active)
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: (done || active)
                                        ? AppColors.primaryText
                                        : AppColors.secondaryText,
                                  ),
                                ),
                              ),
                              Text(
                                timeLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Live Pharmacy Chat
              MediCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pharmacy Chat',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryText,
                          ),
                        ),
                        Text(
                          order.pharmacyName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    StreamBuilder<List<Map<String, dynamic>>>(
                      stream: DeliveryService.instance.watchOrderChat(order.id),
                      builder: (context, chatSnap) {
                        final msgs = chatSnap.data ?? const [];
                        if (msgs.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Coordinate pickup or counter arrival with the pharmacy here.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            for (final m in msgs.take(6))
                              Align(
                                alignment: m['senderRole'] == 'delivery_partner'
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: m['senderRole'] == 'delivery_partner'
                                        ? AppColors.primary
                                        : AppColors.lightPurple,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    (m['text'] as String?) ?? '',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: m['senderRole'] == 'delivery_partner'
                                          ? AppColors.white
                                          : AppColors.primaryText,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _chatCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Message pharmacy...',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                          ),
                          onPressed: () async {
                            final txt = _chatCtrl.text.trim();
                            if (txt.isEmpty) return;
                            _chatCtrl.clear();
                            await DeliveryService.instance.sendChatMessage(
                              orderId: order.id,
                              senderUid: widget.profile.uid,
                              senderName: widget.profile.name,
                              text: txt,
                            );
                          },
                          icon: const Icon(Icons.send_rounded, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RouteNavigationScreen(
                              order: order,
                              profile: widget.profile,
                            ),
                          ),
                        );
                      },
                      child: const Text('Navigate'),
                    ),
                  ),
                  if (!order.isCompleted) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed:
                            _updating ? null : () => _advanceStage(order),
                        child: _updating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : Text(_nextActionLabel(order)),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: StatusBadge.success('Delivery Completed'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
