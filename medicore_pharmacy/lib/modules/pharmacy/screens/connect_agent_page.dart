import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/pharmacy_order_model.dart';
import '../services/pharmacy_service.dart';

class ConnectAgentPage extends StatefulWidget {
  final PharmacyProfile profile;
  final List<PharmacyOrderRecord> orders;
  final PharmacyOrderRecord? selectedOrder;

  const ConnectAgentPage({
    super.key,
    required this.profile,
    required this.orders,
    this.selectedOrder,
  });

  @override
  State<ConnectAgentPage> createState() => _ConnectAgentPageState();
}

class _ConnectAgentPageState extends State<ConnectAgentPage> {
  String? _selectedOrderId;
  final _chatCtrl = TextEditingController();
  bool _assigning = false;

  @override
  void didUpdateWidget(covariant ConnectAgentPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedOrder != null &&
        widget.selectedOrder!.id != oldWidget.selectedOrder?.id) {
      _selectedOrderId = widget.selectedOrder!.id;
    }
  }

  @override
  void dispose() {
    _chatCtrl.dispose();
    super.dispose();
  }

  List<PharmacyOrderRecord> get _eligibleOrders => widget.orders
      .where((o) =>
          o.isPreparing || o.isReadyForPickup || o.isOutForDelivery)
      .toList();

  PharmacyOrderRecord? _resolveOrder(List<PharmacyOrderRecord> eligible) {
    if (eligible.isEmpty) return null;
    if (_selectedOrderId != null) {
      for (final o in eligible) {
        if (o.id == _selectedOrderId) return o;
      }
    }
    if (widget.selectedOrder != null) {
      for (final o in eligible) {
        if (o.id == widget.selectedOrder!.id) return o;
      }
    }
    return eligible.first;
  }

  Future<void> _callPhone(String phone) async {
    if (phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _connectAgent(
    PharmacyOrderRecord order,
    DeliveryAgentSummary agent,
  ) async {
    setState(() => _assigning = true);
    try {
      final otp = await PharmacyService.instance.assignDeliveryAgent(
        order: order,
        agent: agent,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Assigned ${agent.name} to #${order.id} · Handover OTP: $otp',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _assigning = false);
    }
  }

  void _showAgentDetails(DeliveryAgentSummary agent) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(agent.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _row('Status', agent.isOnline ? 'Online' : 'Offline'),
            _row('Rating', '${agent.rating.toStringAsFixed(2)} ★'),
            _row('Completed', '${agent.completedDeliveries} deliveries'),
            _row('Vehicle', agent.vehicle),
            if (agent.phone.isNotEmpty) _row('Phone', agent.phone),
            if (agent.partnerId != null) _row('Partner ID', agent.partnerId!),
          ],
        ),
        actions: [
          if (agent.phone.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _callPhone(agent.phone);
              },
              icon: const Icon(Icons.call_outlined, size: 17),
              label: const Text('Call'),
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
                style: const TextStyle(
                    fontSize: 12.5, color: AppColors.secondaryText)),
            Text(v,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final eligible = _eligibleOrders;
    final activeOrder = _resolveOrder(eligible);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Header
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connect Agent',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  Text(
                    'Pickup coordination & live chat',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            if (eligible.length > 1 && activeOrder != null)
              DropdownButton<String>(
                value: activeOrder.id,
                underline: const SizedBox.shrink(),
                items: eligible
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

        if (activeOrder == null)
          MediCard(
            padding: const EdgeInsets.all(20),
            child: const Text(
              'No active orders ready for delivery agent assignment yet. Accept and prepare an order first.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
            ),
          )
        else if (activeOrder.hasAssignedAgent) ...[
          // Assigned Agent Card
          MediCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    StatusBadge.success(
                      activeOrder.deliveryStatus == 'arrived_pharmacy'
                          ? 'At Pharmacy'
                          : 'En Route to Pharmacy',
                    ),
                    Text(
                      'Order #${activeOrder.id}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.lightPurple,
                      child: Text(
                        activeOrder.deliveryPartnerName[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeOrder.deliveryPartnerName,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryText,
                            ),
                          ),
                          Text(
                            'Customer: ${activeOrder.customerName}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightPurple,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Handover Pickup Code',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'Share with rider at pickup',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        activeOrder.handoverOtp ?? '—',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _callPhone(activeOrder.deliveryPartnerPhone),
                        icon: const Icon(Icons.call_outlined, size: 16),
                        label: const Text('Call Agent'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor:
                              AppColors.lightPurple.withValues(alpha: 0.45),
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(
                            color: AppColors.lightPurpleBorder,
                          ),
                        ),
                        onPressed: () async {
                          await PharmacyService.instance
                              .pingAgentReady(activeOrder);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Pickup ready ping sent to agent.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.notifications_active_outlined,
                            size: 16),
                        label: const Text('Ping Ready'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Agent Chat Card
          _AgentChatCard(
            orderId: activeOrder.id,
            pharmacyUid: widget.profile.uid,
            pharmacyName: widget.profile.name,
            agentName: activeOrder.deliveryPartnerName,
            chatCtrl: _chatCtrl,
          ),
          const SizedBox(height: 14),
        ],

        // Nearby / Available Delivery Partners
        StreamBuilder<List<DeliveryAgentSummary>>(
          stream: PharmacyService.instance.watchAvailableAgents(),
          builder: (context, snapshot) {
            final agents = snapshot.data ?? const <DeliveryAgentSummary>[];
            final onlineCount = agents.where((a) => a.isOnline).length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Nearby Standby Agents',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                    StatusBadge.purple('$onlineCount Online'),
                  ],
                ),
                const SizedBox(height: 10),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (agents.isEmpty)
                  MediCard(
                    padding: const EdgeInsets.all(20),
                    child: const Text(
                      'No approved delivery partners found in Medi Core yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  )
                else
                  for (final agent in agents) ...[
                    MediCard(
                      padding: const EdgeInsets.all(12),
                      onTap: () => _showAgentDetails(agent),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.lightPurple,
                            child: Text(
                              agent.name.isNotEmpty
                                  ? agent.name[0].toUpperCase()
                                  : 'D',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        agent.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: agent.isOnline
                                            ? AppColors.success
                                            : AppColors.secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${agent.rating.toStringAsFixed(1)} ★ · ${agent.vehicle}${agent.distanceKm != null ? ' · ${agent.distanceKm!.toStringAsFixed(1)} km' : ''}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (agent.phone.isNotEmpty)
                            IconButton(
                              onPressed: () => _callPhone(agent.phone),
                              icon: const Icon(
                                Icons.call_outlined,
                                size: 19,
                                color: AppColors.primary,
                              ),
                            ),
                          if (activeOrder != null && !activeOrder.hasAssignedAgent)
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14),
                              ),
                              onPressed: _assigning
                                  ? null
                                  : () => _connectAgent(activeOrder, agent),
                              child: const Text('Connect'),
                            )
                          else
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                              ),
                              onPressed: () => _showAgentDetails(agent),
                              child: const Text('Details'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AgentChatCard extends StatelessWidget {
  final String orderId;
  final String pharmacyUid;
  final String pharmacyName;
  final String agentName;
  final TextEditingController chatCtrl;

  const _AgentChatCard({
    required this.orderId,
    required this.pharmacyUid,
    required this.pharmacyName,
    required this.agentName,
    required this.chatCtrl,
  });

  Future<void> _send(String text) async {
    await PharmacyService.instance.sendChatMessage(
      orderId: orderId,
      senderUid: pharmacyUid,
      senderName: pharmacyName,
      text: text,
    );
    chatCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return MediCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Agent Chat',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<OrderChatMessage>>(
            stream: PharmacyService.instance.watchOrderChat(orderId),
            builder: (context, snapshot) {
              final msgs = snapshot.data ?? const <OrderChatMessage>[];
              if (msgs.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Start coordinating pickup with $agentName...',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final m in msgs)
                    Align(
                      alignment: m.senderRole == 'pharmacy'
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: m.senderRole == 'pharmacy'
                              ? AppColors.primary
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          m.text,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: m.senderRole == 'pharmacy'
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                label: const Text('Packed & ready', style: TextStyle(fontSize: 11.5)),
                onPressed: () => _send('Order #$orderId is packed and ready at counter.'),
              ),
              ActionChip(
                label: const Text('Bring insulated bag', style: TextStyle(fontSize: 11.5)),
                onPressed: () => _send('Please bring an insulated cold-chain bag.'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: chatCtrl,
                  decoration: InputDecoration(
                    hintText: 'Message $agentName...',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () => _send(chatCtrl.text),
                icon: const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
