import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../models/prescription.dart';
import '../theme/app_colors.dart';

/// Visual preview of an uploaded image or PDF prescription attachment.
class PrescriptionPreviewCard extends StatelessWidget {
  const PrescriptionPreviewCard({
    super.key,
    required this.attachment,
    this.compact = false,
  });

  final PrescriptionAttachment attachment;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final accent = attachment.previewAccentColor;

    if (compact) {
      return Container(
        width: 58,
        height: 68,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: attachment.isPdf ? AppColors.errorContainer : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              attachment.isPdf
                  ? Icons.picture_as_pdf_rounded
                  : Icons.receipt_long_rounded,
              color: attachment.isPdf ? AppColors.error : accent,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              attachment.isPdf ? 'PDF' : 'IMG',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: attachment.isPdf ? AppColors.error : accent,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineStrong),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  attachment.isPdf
                      ? Icons.picture_as_pdf_rounded
                      : Icons.medical_information_rounded,
                  color: attachment.isPdf ? AppColors.error : accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.clinicName,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    Text(
                      '${attachment.doctorName} • ${attachment.dateLabel}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: attachment.isPdf
                      ? AppColors.errorContainer
                      : AppColors.secondary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  attachment.isPdf ? 'PDF • ${attachment.fileSizeLabel}' : 'IMAGE • ${attachment.fileSizeLabel}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: attachment.isPdf ? AppColors.error : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          if (attachment.imageDataUrl != null &&
              attachment.imageDataUrl!.startsWith('data:image')) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                base64Decode(attachment.imageDataUrl!.split(',').last),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Rx',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.notes,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryText,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'File: ${attachment.fileName}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
