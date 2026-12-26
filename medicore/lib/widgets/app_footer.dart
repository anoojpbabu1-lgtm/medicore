import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'info_modals.dart';
import 'medi_logo.dart';

/// Professional customer-facing website footer with interactive support & legal modals.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 840;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 36),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.maxContentWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: _brandColumn(context, state)),
                      const SizedBox(width: 28),
                      Expanded(flex: 2, child: _exploreColumn(state)),
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: _supportColumn(context)),
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: _socialColumn(state)),
                    ],
                  )
                else ...[
                  _brandColumn(context, state),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 28,
                    runSpacing: 24,
                    children: [
                      SizedBox(width: 150, child: _exploreColumn(state)),
                      SizedBox(width: 170, child: _supportColumn(context)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _socialColumn(state),
                ],
                const SizedBox(height: 26),
                const Divider(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      '© 2026 Medi Core Healthcare Technologies. Frontend Customer Prototype.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 14,
                            color: AppColors.success,
                          ),
                          SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '100% Licensed Partner Pharmacies',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0A7456),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandColumn(BuildContext context, AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MediLogo(size: 38, showSubtitle: true),
        const SizedBox(height: 12),
        const Text(
          'Compare prices across verified neighborhood pharmacies, upload digital prescriptions, and get genuine medicines delivered fast to your doorstep.',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => showFooterInfoDialog(
            context,
            title: 'About Medi Core',
            body:
                'Medi Core connects patients with licensed local pharmacies for transparent price comparison, safe prescription verification, and rapid doorstep delivery.\n\n• 100% Genuine Batch-Verified Stock\n• Real-time Pharmacy Distance & Price Comparison\n• Express 15-30 Min Local Delivery',
          ),
          child: const Text('About Medi Core →'),
        ),
      ],
    );
  }

  Widget _exploreColumn(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Customer Services',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 10),
        _footerLink('Browse Medicines', () => state.openMedicines()),
        _footerLink('Compare Pharmacies', () => state.openPharmacyComparison()),
        _footerLink('Upload Prescription', state.openPrescriptionUpload),
        _footerLink('Track My Orders', () => state.selectSection(AppSection.orders)),
        _footerLink('Shopping Cart', state.openCart),
      ],
    );
  }

  Widget _supportColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Support & Legal',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 10),
        _footerLink(
          'About Medi Core',
          () => showFooterInfoDialog(
            context,
            title: 'About Medi Core',
            body:
                'Medi Core makes healthcare essentials accessible by pairing neighborhood pharmacies with modern price comparison and pharmacist-verified digital prescriptions.',
          ),
        ),
        _footerLink(
          'Contact',
          () => showFooterInfoDialog(
            context,
            title: 'Contact Medi Core Support',
            body:
                '24/7 Patient Care Helpline: +91 80 4900 1200\nEmail: care@medicore-health.example\nHeadquarters: 100ft Road, Indiranagar, Bengaluru 560038',
          ),
        ),
        _footerLink(
          'Help and Support',
          () => showFooterInfoDialog(
            context,
            title: 'Help & Frequently Asked Questions',
            body:
                '1. How do I order prescription medicines?\nUpload a photo or PDF on the Prescription page. A licensed pharmacist verifies it within minutes.\n\n2. Why can my cart only hold items from one pharmacy?\nEach order is dispatched directly by your chosen pharmacy so medicines arrive fast in a single sealed package.\n\n3. Can I compare prices?\nYes! Tap Compare on any medicine card or open Nearby Pharmacies to see prices and delivery ETAs side-by-side.',
          ),
        ),
        _footerLink(
          'Privacy Policy',
          () => showFooterInfoDialog(
            context,
            title: 'Privacy Policy',
            body:
                'Your prescription documents, delivery addresses, and order history are strictly confidential and used solely for pharmacist verification and doorstep delivery.',
          ),
        ),
        _footerLink(
          'Terms and Conditions',
          () => showFooterInfoDialog(
            context,
            title: 'Terms & Conditions',
            body:
                'Schedule H/H1 medicines require a valid registered medical practitioner prescription verified by the dispensing pharmacy before dispatch.',
          ),
        ),
      ],
    );
  }

  Widget _socialColumn(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Connect With Us',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _socialBtn(Icons.camera_alt_outlined, 'Instagram', state),
            _socialBtn(Icons.alternate_email_rounded, 'X / Twitter', state),
            _socialBtn(Icons.business_center_outlined, 'LinkedIn', state),
            _socialBtn(Icons.play_circle_outline_rounded, 'YouTube', state),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'care@medicore-health.example\n24x7 Care: +91 80 4900 1200',
          style: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: AppColors.secondaryText,
          ),
        ),
      ],
    );
  }

  Widget _footerLink(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: InkWell(
        onTap: onTap,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.secondaryText,
          ),
        ),
      ),
    );
  }

  Widget _socialBtn(IconData icon, String name, AppState state) {
    return InkWell(
      onTap: () => state.showToast('Opened Medi Core on $name'),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.secondary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 19, color: AppColors.primary),
      ),
    );
  }
}
