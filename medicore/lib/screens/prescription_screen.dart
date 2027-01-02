import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../models/prescription.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/cart_helper.dart';
import '../widgets/prescription_preview.dart';
import '../widgets/rx_image_helper.dart';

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

  Future<void> _pickImageDirectly(ImageSource source) async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: source,
        imageQuality: 84,
        maxWidth: 1600,
      );
      if (pickedFile == null) return;
      final bytes = await pickedFile.readAsBytes();
      final kb = (bytes.lengthInBytes / 1024).ceil();
      final sizeLabel =
          kb >= 1024 ? '${(kb / 1024).toStringAsFixed(1)} MB' : '$kb KB';
      final dataUrl = await encodePrescriptionImageDataUrl(bytes);
      if (!mounted) return;
      setState(() {
        _stagedAttachment = PrescriptionAttachment(
          id: 'rx_upload_${DateTime.now().millisecondsSinceEpoch}',
          fileName: pickedFile.name,
          fileType: 'image',
          fileSizeLabel: sizeLabel,
          doctorName: 'Uploaded Rx',
          clinicName: 'Uploaded Prescription Photo',
          dateLabel: 'Today',
          notes: _notesCtrl.text.trim().isNotEmpty
              ? _notesCtrl.text.trim()
              : 'Uploaded prescription for pharmacist verification',
          suggestedMedicineIds: const [],
          previewAccentColor: AppColors.primary,
          imageDataUrl: dataUrl,
        );
      });
    } catch (e) {
      if (!mounted) return;
      AppStateScope.of(context).showToast(
        'Could not pick prescription image: $e',
        isError: true,
      );
    }
  }

  Future<void> _submit() async {
    final state = AppStateScope.of(context);
    if (_stagedAttachment == null) {
      state.showToast('Please select or upload a prescription first.', isError: true);
      return;
    }
    final targetPharmacyId =
        state.pharmacies.any((p) => p.id == _selectedPharmacyId)
            ? _selectedPharmacyId
            : state.selectedCartPharmacyId;
    setState(() => _isSubmitting = true);
    try {
      await state.submitPrescription(
        attachment: _stagedAttachment!,
        pharmacyId: targetPharmacyId,
        customerNotes: _notesCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _stagedAttachment = null;
        _notesCtrl.clear();
      });
    } catch (e) {
      if (!mounted) return;
      state.showToast('Could not submit prescription: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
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
                  onTap: () => _pickImageDirectly(ImageSource.gallery),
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
                          'Supports JPG, PNG images up to 5 MB',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  _pickImageDirectly(ImageSource.gallery),
                              icon: const Icon(
                                Icons.upload_file_rounded,
                                size: 18,
                              ),
                              label: const Text('Upload Photo'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _pickImageDirectly(ImageSource.camera),
                              icon: const Icon(
                                Icons.camera_alt_rounded,
                                size: 18,
                              ),
                              label: const Text('Take Photo'),
                            ),
                          ],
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
            initialValue: state.pharmacies.any((p) => p.id == _selectedPharmacyId)
                ? _selectedPharmacyId
                : state.selectedCartPharmacyId,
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
