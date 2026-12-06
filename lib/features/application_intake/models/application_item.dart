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
    this.draftFormUpdatedAt,
