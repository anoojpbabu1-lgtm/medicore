import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/delivery_models.dart';
import '../services/delivery_service.dart';

class SupportScreen extends StatefulWidget {
  final DeliveryPartnerProfile profile;

  const SupportScreen({super.key, required this.profile});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'Order Issue';
  bool _submitting = false;

  static const _faqs = [
    (
      q: 'What if the customer is unreachable at drop-off?',
      a: 'Use the Call Customer button on the Active Delivery screen. Wait 5 minutes and raise a support ticket if unreachable.'
    ),
    (
      q: 'How do I verify the handover OTP?',
      a: 'Ask the customer for the 4-digit OTP shown on their order tracking screen before marking Delivery Completed.'
    ),
    (
      q: 'When are delivery earnings settled?',
      a: 'Completed delivery fees and bonuses are recorded immediately in Transaction History and settled per payout cycle.'
    ),
  ];

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitTicket() async {
    if (_subjectCtrl.text.trim().isEmpty || _descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a subject and description.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await DeliveryService.instance.submitSupportTicket(
        profile: widget.profile,
        subject: _subjectCtrl.text,
        category: _category,
        description: _descCtrl.text,
      );
      _subjectCtrl.clear();
      _descCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Support ticket submitted to Medi Core Admin.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit ticket: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _callHelpline() async {
    final uri = Uri(scheme: 'tel', path: '+918040001122');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // Contact Support Card
          MediCard(
            color: AppColors.lightPurple,
            borderColor: AppColors.primary.withValues(alpha: 0.2),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.headset_mic_rounded,
                    color: AppColors.primary, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '24/7 Partner Help Center',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      Text(
                        'Urgent issue during an active delivery?',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: _callHelpline,
                  child: const Text('Call'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Report an Issue Form
          MediCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Report an Issue',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    'Order Issue',
                    'Payout / Earnings',
                    'App / Navigation',
                    'Account & KYC',
                  ]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _subjectCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'Brief summary of the issue',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Include Order ID if applicable...',
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: _submitting ? null : _submitTicket,
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : const Text('Submit Support Ticket'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // FAQs
          const Text(
            'Frequently Asked Questions',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          for (final faq in _faqs) ...[
            MediCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  faq.q,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      faq.a,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),

          // Previous Support Tickets
          const Text(
            'Previous Support Tickets',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<SupportTicketRecord>>(
            stream:
                DeliveryService.instance.watchSupportTickets(widget.profile.uid),
            builder: (context, snapshot) {
              final tickets = snapshot.data ?? const <SupportTicketRecord>[];
              if (tickets.isEmpty) {
                return MediCard(
                  padding: const EdgeInsets.all(16),
                  child: const Text(
                    'No previous support tickets.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final t in tickets) ...[
                    MediCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${t.id} · ${t.category}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              t.status == 'Resolved'
                                  ? StatusBadge.success('Resolved')
                                  : StatusBadge.warning(t.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.subject,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t.description,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
