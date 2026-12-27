import 'package:cloud_firestore/cloud_firestore.dart';

import 'application_status.dart';
import 'milestone.dart';

/// One application, stored at applications/{applicationId}.
class ApplicationItem {
  const ApplicationItem({
    required this.applicationId,
    required this.customerId,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.serviceId,
    required this.serviceName,
    required this.categoryId,
    required this.requiredDocuments,
    required this.governmentFee,
    required this.serviceFee,
    required this.additionalCharges,
    required this.applicationData,
    required this.status,
    required this.priority,
    this.assignedStaffId,
    this.assignedStaffName,
    this.staffRemarks,
    this.milestone = 'submitted',
    this.preparedForm = const {},
    this.draftFormPath,
    this.draftFormName,
    this.draftFormStatus = 'none',
    this.draftFormRemark = '',
    this.kycSnapshot = const {},
    this.finalDocumentPath,
    this.finalDocumentName,
    this.paymentStatus = 'unpaid',
    this.createdAt,
    this.submittedAt,
    this.updatedAt,
  });

  final String applicationId;
  final String customerId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String serviceId;
  final String serviceName;
  final String categoryId;

  /// Copy of the service's document list at the time of applying.
  final List<String> requiredDocuments;
  final int governmentFee;
  final int serviceFee;
  final int additionalCharges;
  final Map<String, dynamic> applicationData;
  final ApplicationStatus status;
  final ApplicationPriority priority;
  final String? assignedStaffId;
  final String? assignedStaffName;
  final String? staffRemarks;

  /// Stage reached by staff: see [Milestone].
  final String milestone;

  /// Official-form answers typed by staff (US-18).
  final Map<String, String> preparedForm;

  /// Prepared draft form file (US-19) and the customer's answer (US-20):
  /// none | awaiting_confirmation | confirmed | correction_requested
  final String? draftFormPath;
  final String? draftFormName;
  final String draftFormStatus;
  final String draftFormRemark;

  /// Copy of the customer's verified KYC at the time of applying, so
  /// staff can prepare the form without access to the KYC record.
  final Map<String, String> kycSnapshot;

  /// The finished government certificate / confirmation slip (US-30).
  final String? finalDocumentPath;
  final String? finalDocumentName;

  /// unpaid | paid (US-23).
  final String paymentStatus;
  final DateTime? createdAt;
  final DateTime? submittedAt;
  final DateTime? updatedAt;

  int get totalFee => governmentFee + serviceFee + additionalCharges;

  bool get isPaid => paymentStatus == 'paid';

  bool get hasFinalDocument => (finalDocumentPath ?? '').isNotEmpty;

  bool get hasDraftForm => (draftFormPath ?? '').isNotEmpty;

  /// Index 0..4 of the current tracker stage, or -1 for a draft.
  int get stageIndex {
    if (status == ApplicationStatus.draft) return -1;
    if (status == ApplicationStatus.completed) return Milestone.completed.index;
    final reached = Milestone.fromId(milestone).index;
    return reached > Milestone.submittedToOffice.index
        ? Milestone.submittedToOffice.index
        : reached;
  }

  /// Keys of [applicationData] with the label shown to people.
  static const Map<String, String> dataLabels = {
    'applicantName': 'Applicant name',
    'contactPhone': 'Contact phone',
    'preferredOffice': 'Preferred government office / district',
    'existingDocumentNumber': 'Existing document number (if any)',
    'purpose': 'Purpose of application',
    'additionalNotes': 'Additional notes',
  };

  List<MapEntry<String, String>> get dataRows => [
    for (final entry in dataLabels.entries)
      MapEntry(entry.value, (applicationData[entry.key] ?? '').toString()),
  ];

  static ApplicationItem fromMap(String id, Map<String, dynamic> map) {
    return ApplicationItem(
      applicationId: id,
      customerId: map['customerId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      customerEmail: map['customerEmail'] as String? ?? '',
      customerPhone: map['customerPhone'] as String? ?? '',
      serviceId: map['serviceId'] as String? ?? '',
      serviceName: map['serviceName'] as String? ?? '',
      categoryId: map['categoryId'] as String? ?? '',
      requiredDocuments: map['requiredDocuments'] is List
          ? (map['requiredDocuments'] as List).whereType<String>().toList()
          : const [],
      governmentFee: _int(map['governmentFee']),
      serviceFee: _int(map['serviceFee']),
      additionalCharges: _int(map['additionalCharges']),
      applicationData: map['applicationData'] is Map
          ? Map<String, dynamic>.from(map['applicationData'] as Map)
          : <String, dynamic>{},
      status: ApplicationStatus.fromId(map['status'] as String?),
      priority: ApplicationPriority.fromId(map['priority'] as String?),
      assignedStaffId: map['assignedStaffId'] as String?,
      assignedStaffName: map['assignedStaffName'] as String?,
      staffRemarks: map['staffRemarks'] as String?,
      milestone: map['milestone'] as String? ?? 'submitted',
      preparedForm: _stringMap(map['preparedForm']),
      draftFormPath: map['draftFormPath'] as String?,
      draftFormName: map['draftFormName'] as String?,
      draftFormStatus: map['draftFormStatus'] as String? ?? 'none',
      draftFormRemark: map['draftFormRemark'] as String? ?? '',
      kycSnapshot: _stringMap(map['kycSnapshot']),
      finalDocumentPath: map['finalDocumentPath'] as String?,
      finalDocumentName: map['finalDocumentName'] as String?,
      paymentStatus: map['paymentStatus'] as String? ?? 'unpaid',
      createdAt: _date(map['createdAt']),
      submittedAt: _date(map['submittedAt']),
      updatedAt: _date(map['updatedAt']),
    );
  }

  /// Queue order: active work first, then High > Medium > Low,
  /// then the oldest submission first.
  static int compareForQueue(ApplicationItem a, ApplicationItem b) {
    final aActive = a.status.isActiveWork ? 0 : 1;
    final bActive = b.status.isActiveWork ? 0 : 1;
    if (aActive != bActive) return aActive.compareTo(bActive);

    final byPriority = a.priority.rank.compareTo(b.priority.rank);
    if (byPriority != 0) return byPriority;

    final aDate = a.submittedAt;
    final bDate = b.submittedAt;
    if (aDate != null && bDate != null) {
      final byDate = aDate.compareTo(bDate);
      if (byDate != 0) return byDate;
    } else if (aDate != null) {
      return -1;
    } else if (bDate != null) {
      return 1;
    }
    return a.applicationId.compareTo(b.applicationId);
  }

  static Map<String, String> _stringMap(Object? v) => v is Map
      ? {
          for (final e in v.entries)
            e.key.toString(): (e.value ?? '').toString(),
        }
      : <String, String>{};

  static int _int(Object? v) => v is num ? v.toInt() : 0;

  static DateTime? _date(Object? v) => v is Timestamp ? v.toDate() : null;
}
