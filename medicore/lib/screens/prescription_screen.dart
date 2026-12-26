import 'package:material_ui/material_ui.dart';
import '../data/sample_orders.dart';
import '../models/prescription.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/cart_helper.dart';
import '../widgets/prescription_preview.dart';

/// Dedicated Prescription Upload & History page.
class PrescriptionScreen extends StatefulWidget {
  const PrescriptionScreen({super.key});

  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  PrescriptionAttachment? _stagedAttachment;
  String _selectedPharmacyId = 'careplus';
  final _notesCtrl = TextEditingController();
  bool _isDraggingHover = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _openSampleFilePicker() async {
    final customNameCtrl = TextEditingController();
    final customDoctorCtrl = TextEditingController(text: 'Dr. R. Kulkarni');
    var customIsPdf = false;

    final picked = await showDialog<PrescriptionAttachment>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Select Prescription Image or PDF'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose a sample prescription file from your device or enter custom file details for this frontend demo:',
                    style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 12),
                  for (final file in availableSamplePrescriptionFiles)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () => Navigator.of(ctx).pop(file),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.outline),
                          ),
                          child: Row(
                            children: [
                              PrescriptionPreviewCard(
                                attachment: file,
                                compact: true,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      file.fileName,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${file.doctorName} • ${file.fileSizeLabel}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.secondaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      file.notes,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  const Divider(height: 24),
                  const Text(
                    'Or Attach Custom File',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: customNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'File Name (e.g. my_prescription.pdf)',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: customDoctorCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Doctor Name',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Image'),
                        selected: !customIsPdf,
                        onSelected: (_) =>
                            setModalState(() => customIsPdf = false),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('PDF'),
                        selected: customIsPdf,
                        onSelected: (_) =>
                            setModalState(() => customIsPdf = true),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final rawName = customNameCtrl.text.trim();
                final finalName = rawName.isEmpty
                    ? (customIsPdf
                        ? 'Patient_Rx_Upload.pdf'
                        : 'Patient_Rx_Photo.jpg')
                    : rawName;
                Navigator.of(ctx).pop(
                  PrescriptionAttachment(
                    id: 'rx_custom_${DateTime.now().millisecondsSinceEpoch}',
                    fileName: finalName,
                    fileType: customIsPdf ? 'pdf' : 'image',
                    fileSizeLabel: customIsPdf ? '540 KB' : '1.4 MB',
                    doctorName: customDoctorCtrl.text.trim().isEmpty
                        ? 'Dr. R. Kulkarni'
                        : customDoctorCtrl.text.trim(),
                    clinicName: 'Uploaded Digital Document',
                    dateLabel: '13 Dec 2026',
                    notes: 'Amoxicillin 500 mg + Paracetamol 500 mg',
                    suggestedMedicineIds: const ['amoxicillin_500', 'paracetamol_500'],
                    previewAccentColor: AppColors.accent,
                  ),
                );
              },
              child: const Text('Attach Custom File'),
            ),
          ],
        ),
      ),
    );

    customNameCtrl.dispose();
    customDoctorCtrl.dispose();

    if (picked != null && mounted) {
      setState(() {
        _stagedAttachment = picked;
        _notesCtrl.text = picked.notes;
      });
    }
  }

  Future<void> _submit() async {
    final state = AppStateScope.of(context);
    if (_stagedAttachment == null) {
      state.showToast('Please select a prescription image or PDF first.', isError: true);
      return;
    }
    setState(() => _isSubmitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    state.submitPrescription(
      attachment: _stagedAttachment!,
      pharmacyId: _selectedPharmacyId,
      customerNotes: _notesCtrl.text,
    );
    setState(() {
      _stagedAttachment = null;
      _notesCtrl.clear();
      _isSubmitting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);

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
                      'Upload Prescription',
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isDesktop) ...[
                            TextButton.icon(
                              onPressed: state.popRoute,
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                              label: const Text('Back'),
                            ),
                            const SizedBox(height: 6),
                          ],
                          const Text(
                            'Prescription Upload & Verification',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Upload a photo or PDF of your doctor’s prescription. Verified nearby pharmacists will review and confirm medicines promptly.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (isDesktop)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: _buildUploadPanel(state),
                                ),
                                const SizedBox(width: 22),
                                Expanded(
                                  flex: 6,
                                  child: _buildHistoryPanel(context, state),
                                ),
                              ],
                            )
                          else ...[
                            _buildUploadPanel(state),
                            const SizedBox(height: 24),
                            _buildHistoryPanel(context, state),
                          ],
                        ],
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

  Widget _buildUploadPanel(AppState state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Interactive Drag-and-Drop Visual Drop Zone
          MouseRegion(
            onEnter: (_) => setState(() => _isDraggingHover = true),
            onExit: (_) => setState(() => _isDraggingHover = false),
            child: DragTarget<PrescriptionAttachment>(
              onWillAcceptWithDetails: (_) => true,
              onAcceptWithDetails: (details) {
                setState(() {
                  _stagedAttachment = details.data;
                  _notesCtrl.text = details.data.notes;
                });
              },
              builder: (context, candidateData, rejectedData) {
                final highlighted =
                    _isDraggingHover || candidateData.isNotEmpty;
                return InkWell(
                  onTap: _openSampleFilePicker,
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    decoration: BoxDecoration(
                      color: highlighted
                          ? AppColors.secondary.withValues(alpha: 0.7)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: highlighted
                            ? AppColors.primary
                            : AppColors.outlineStrong,
                        width: highlighted ? 1.8 : 1.3,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cloud_upload_outlined,
                            size: 30,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Drag & drop or tap to upload prescription',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Supports JPG, PNG images and PDF files up to 10 MB',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _openSampleFilePicker,
                          icon: const Icon(Icons.folder_open_rounded, size: 18),
                          label: const Text('Choose Image / PDF File'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          if (_stagedAttachment != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'File Preview',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _stagedAttachment = null;
                      _notesCtrl.clear();
                    });
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: const Text('Remove File'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            PrescriptionPreviewCard(attachment: _stagedAttachment!),
          ],

          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _selectedPharmacyId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Preferred Pharmacy for Verification',
              prefixIcon: Icon(Icons.local_pharmacy_outlined),
            ),
            items: [
              for (final p in state.pharmacies)
                DropdownMenuItem(
                  value: p.id,
                  child: Text(
                    '${p.name} (${p.distanceLabel})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (id) {
              if (id != null) setState(() => _selectedPharmacyId = id);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notes for Pharmacist (Optional)',
              hintText: 'e.g. Call me before dispatching substitute brands',
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 19),
              label: Text(
                _isSubmitting ? 'Submitting...' : 'Submit Prescription',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryPanel(BuildContext context, AppState state) {
    final records = state.prescriptions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prescription History (${records.length})',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 12),
        for (final rec in records) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PrescriptionPreviewCard(
                      attachment: rec.attachment,
                      compact: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '#${rec.id}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryText,
                                ),
                              ),
                              _statusChip(rec.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            rec.attachment.fileName,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${rec.pharmacyName} • ${rec.uploadedAt}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            rec.reviewerNote,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (rec.status == PrescriptionStatus.pendingVerification)
                      OutlinedButton.icon(
                        onPressed: () =>
                            state.simulateVerifyPrescription(rec.id),
                        icon: const Icon(Icons.verified_rounded, size: 17),
                        label: const Text('Simulate Pharmacist Verify'),
                      ),
                    if (rec.status == PrescriptionStatus.verified)
                      FilledButton.icon(
                        onPressed: () async {
                          for (final medId
                              in rec.attachment.suggestedMedicineIds) {
                            await handleAddToCartWithPrompt(
                              context,
                              state.medicineById(medId),
                            );
                          }
                          state.selectPrescriptionForOrder(rec.id);
                          state.openCart();
                        },
                        icon: const Icon(Icons.shopping_cart_checkout_rounded, size: 17),
                        label: const Text('Order Prescribed Medicines'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _statusChip(PrescriptionStatus status) {
    final (bg, fg) = switch (status) {
      PrescriptionStatus.verified => (
        AppColors.successContainer,
        const Color(0xFF0A7456),
      ),
      PrescriptionStatus.pendingVerification => (
        AppColors.warningContainer,
        const Color(0xFF9C6400),
      ),
      PrescriptionStatus.actionNeeded => (
        AppColors.errorContainer,
        AppColors.error,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
