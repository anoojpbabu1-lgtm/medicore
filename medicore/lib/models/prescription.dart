import 'package:material_ui/material_ui.dart';

/// Pharmacist verification stage for an uploaded prescription.
enum PrescriptionStatus {
  pendingVerification,
  verified,
  actionNeeded,
}

extension PrescriptionStatusX on PrescriptionStatus {
  String get label => switch (this) {
    PrescriptionStatus.pendingVerification => 'Pending Verification',
    PrescriptionStatus.verified => 'Verified • Ready to Order',
    PrescriptionStatus.actionNeeded => 'Clarification Needed',
  };
}

/// Previewable prescription attachment (image or PDF document).
class PrescriptionAttachment {
  const PrescriptionAttachment({
    required this.id,
    required this.fileName,
    required this.fileType,
    required this.fileSizeLabel,
    required this.doctorName,
    required this.clinicName,
    required this.dateLabel,
    required this.notes,
    required this.suggestedMedicineIds,
    required this.previewAccentColor,
    this.imageDataUrl,
  });

  final String id;
  final String fileName;
  final String fileType; // 'image' or 'pdf'
  final String fileSizeLabel;
  final String doctorName;
  final String clinicName;
  final String dateLabel;
  final String notes;
  final List<String> suggestedMedicineIds;
  final Color previewAccentColor;
  final String? imageDataUrl;

  bool get isPdf => fileType.toLowerCase() == 'pdf';
}

/// Submitted customer prescription record with review status.
class PrescriptionRecord {
  const PrescriptionRecord({
    required this.id,
    required this.attachment,
    required this.uploadedAt,
    required this.status,
    required this.pharmacyName,
    required this.reviewerNote,
  });

  final String id;
  final PrescriptionAttachment attachment;
  final String uploadedAt;
  final PrescriptionStatus status;
  final String pharmacyName;
  final String reviewerNote;

  PrescriptionRecord copyWith({
    PrescriptionStatus? status,
    String? reviewerNote,
  }) {
    return PrescriptionRecord(
      id: id,
      attachment: attachment,
      uploadedAt: uploadedAt,
      status: status ?? this.status,
      pharmacyName: pharmacyName,
      reviewerNote: reviewerNote ?? this.reviewerNote,
    );
  }
}
