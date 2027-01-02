import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/order.dart';
import '../models/prescription.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/rx_image_helper.dart';
import '../widgets/info_modals.dart';

/// Simulated customer Checkout page with validation, delivery address,
/// prescription attachment, payment methods, and live order placement.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _upiCtrl;
  late final TextEditingController _cardCtrl;
  late final TextEditingController _expiryCtrl;
  late final TextEditingController _cvvCtrl;

  PaymentMethod _paymentMethod = PaymentMethod.upi;
  bool _placingOrder = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final state = AppStateScope.of(context);
    _nameCtrl = TextEditingController(text: state.userProfile.fullName);
    _phoneCtrl = TextEditingController(text: state.userProfile.phone);
    _upiCtrl = TextEditingController(text: 'maya.sharma@okaxis');
    _cardCtrl = TextEditingController(text: '4532 8810 2419 9012');
    _expiryCtrl = TextEditingController(text: '09/29');
    _cvvCtrl = TextEditingController(text: '428');
    _initialized = true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _upiCtrl.dispose();
    _cardCtrl.dispose();
    _expiryCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitOrder(AppState state) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (state.cartItems.isEmpty) {
      state.showToast('Your cart is empty.', isError: true);
      return;
    }

    setState(() => _placingOrder = true);
    final order = await state.placeOrder(
      customerName: _nameCtrl.text.trim(),
      customerPhone: _phoneCtrl.text.trim(),
      deliveryAddress: state.defaultAddress.fullLine,
      paymentMethod: _paymentMethod,
      prescriptionId: state.cartRequiresPrescription
          ? state.selectedPrescriptionIdForOrder
          : null,
    );
    if (!mounted) return;
    setState(() => _placingOrder = false);
    state.openOrderTracking(order.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);
    final pharmacy = state.selectedCartPharmacy;

    return Column(
      children: [
        if (!isDesktop)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(bottom: BorderSide(color: AppColors.outline)),
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    onPressed: state.popRoute,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const Expanded(
                    child: Text(
                      'Checkout',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppBreakpoints.maxContentWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 24 : 16,
                        vertical: 20,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isDesktop) ...[
                              TextButton.icon(
                                onPressed: state.popRoute,
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 18,
                                ),
                                label: const Text('Back to Cart'),
                              ),
                              const SizedBox(height: 6),
                            ],
                            const Text(
                              'Checkout & Delivery Details',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(height: 16),

                            if (isDesktop)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 7,
                                    child: _buildFormsColumn(
                                      context,
                                      state,
                                      pharmacy.name,
                                      pharmacy.deliveryEstimateLabel,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    flex: 4,
                                    child: _buildOrderSummaryCard(state),
                                  ),
                                ],
                              )
                            else ...[
                              _buildFormsColumn(
                                context,
                                state,
                                pharmacy.name,
                                pharmacy.deliveryEstimateLabel,
                              ),
                              const SizedBox(height: 18),
                              _buildOrderSummaryCard(state),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (isDesktop) const AppFooter(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _uploadRxForCheckout(
    AppState state,
    ImageSource source,
  ) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 84,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final kb = (bytes.lengthInBytes / 1024).ceil();
      final sizeLabel =
          kb >= 1024 ? '${(kb / 1024).toStringAsFixed(1)} MB' : '$kb KB';
      final dataUrl = await encodePrescriptionImageDataUrl(bytes);
      await state.submitPrescription(
        attachment: PrescriptionAttachment(
          id: 'rx_checkout_${DateTime.now().millisecondsSinceEpoch}',
          fileName: picked.name,
          fileType: 'image',
          fileSizeLabel: sizeLabel,
          doctorName: 'Uploaded at Checkout',
          clinicName: 'Uploaded Prescription Photo',
          dateLabel: 'Today',
          notes: 'Attached during checkout',
          suggestedMedicineIds: const [],
          previewAccentColor: AppColors.primary,
          imageDataUrl: dataUrl,
        ),
        pharmacyId: state.selectedCartPharmacyId,
        customerNotes: 'Attached while ordering medicine',
      );
    } catch (e) {
      if (!mounted) return;
      state.showToast('Could not upload prescription: $e', isError: true);
    }
  }

  Widget _buildFormsColumn(
    BuildContext context,
    AppState state,
    String pharmacyName,
    String deliveryEta,
  ) {
    return Column(
      children: [
        // Customer Info Card
        _sectionCard(
          title: '1. Customer Information',
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (val) => (val == null || val.trim().length < 2)
                    ? 'Enter your full name'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (val) => (val == null || val.trim().length < 8)
                    ? 'Enter a valid phone number'
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Delivery Address & Selected Pharmacy Card
        _sectionCard(
          title: '2. Delivery Address & Pharmacy',
          trailing: TextButton(
            onPressed: () => showLocationPickerDialog(context),
            child: const Text('Change Address'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.home_work_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.defaultAddress.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            state.defaultAddress.fullLine,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_pharmacy_rounded,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Selected Pharmacy: $pharmacyName • Est. delivery $deliveryEta',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (state.cartRequiresPrescription) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: state.selectedPrescriptionIdForOrder,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Attach Prescription (Rx Items in Cart)',
                    prefixIcon: Icon(Icons.receipt_long_rounded),
                  ),
                  items: [
                    for (final rx in state.prescriptions)
                      DropdownMenuItem<String?>(
                        value: rx.id,
                        child: Text(
                          '#${rx.id} • ${rx.attachment.fileName}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: state.selectPrescriptionForOrder,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _uploadRxForCheckout(state, ImageSource.gallery),
                        icon: const Icon(Icons.upload_file_rounded, size: 17),
                        label: const Text('Upload Rx Photo'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _uploadRxForCheckout(state, ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_rounded, size: 17),
                        label: const Text('Take Rx Photo'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Payment Method Card
        _sectionCard(
          title: '3. Payment Option (Simulated Demo)',
          child: Column(
            children: [
              for (final method in PaymentMethod.values) ...[
                InkWell(
                  onTap: () => setState(() => _paymentMethod = method),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _paymentMethod == method
                          ? AppColors.secondary.withValues(alpha: 0.55)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _paymentMethod == method
                            ? AppColors.primary
                            : AppColors.outline,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _paymentMethod == method
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: _paymentMethod == method
                              ? AppColors.primary
                              : AppColors.secondaryText,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                method.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                method.description,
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
                  ),
                ),
              ],
              if (_paymentMethod == PaymentMethod.upi) ...[
                const SizedBox(height: 6),
                TextFormField(
                  controller: _upiCtrl,
                  decoration: const InputDecoration(
                    labelText: 'UPI ID',
                    hintText: 'yourname@upi',
                  ),
                  validator: (val) => _paymentMethod == PaymentMethod.upi &&
                          (val == null || !val.contains('@'))
                      ? 'Enter a valid UPI ID (e.g. maya@okaxis)'
                      : null,
                ),
              ],
              if (_paymentMethod == PaymentMethod.card) ...[
                const SizedBox(height: 6),
                TextFormField(
                  controller: _cardCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Card Number (Demo)',
                  ),
                  validator: (val) => _paymentMethod == PaymentMethod.card &&
                          (val == null || val.trim().length < 12)
                      ? 'Enter valid demo card digits'
                      : null,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _expiryCtrl,
                        decoration: const InputDecoration(labelText: 'MM/YY'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _cvvCtrl,
                        decoration: const InputDecoration(labelText: 'CVV'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrderSummaryCard(AppState state) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in state.cartItems) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.quantity}x ${item.medicine.name}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '₹${(state.unitPriceForCartItem(item.medicine) * item.quantity).toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
          const Divider(height: 22),
          _summaryRow('Subtotal', '₹${state.cartSubtotal.toStringAsFixed(0)}'),
          const SizedBox(height: 6),
          _summaryRow(
            'Delivery Charges',
            state.cartDeliveryFee == 0
                ? 'FREE'
                : '₹${state.cartDeliveryFee.toStringAsFixed(0)}',
          ),
          if (state.cartDiscount > 0) ...[
            const SizedBox(height: 6),
            _summaryRow(
              'Discount',
              '-₹${state.cartDiscount.toStringAsFixed(0)}',
            ),
          ],
          const Divider(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Amount',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '₹${state.cartTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _placingOrder ? null : () => _submitOrder(state),
              icon: _placingOrder
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_rounded, size: 19),
              label: Text(
                _placingOrder
                    ? 'Confirming Order...'
                    : 'Place Order • ₹${state.cartTotal.toStringAsFixed(0)}',
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Frontend prototype simulation — no real payment is processed.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.secondaryText,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryText,
          ),
        ),
      ],
    );
  }
}
