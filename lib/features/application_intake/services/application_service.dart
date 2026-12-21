import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../authentication/models/app_user.dart';
import '../../service_catalog/models/service_category.dart';
import '../../service_catalog/models/service_item.dart';
import '../models/application_item.dart';
import '../models/application_status.dart';

class ApplicationFailure implements Exception {
  const ApplicationFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class ApplicationService {
  ApplicationService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _apps =>
      _db.collection(AppConstants.applicationsCollection);

  // ---------------- reading ----------------

  List<ApplicationItem> _toList(QuerySnapshot<Map<String, dynamic>> snap) =>
      snap.docs.map((d) => ApplicationItem.fromMap(d.id, d.data())).toList();

  Stream<List<ApplicationItem>> watchForCustomer(String uid) {
    return _apps.where('customerId', isEqualTo: uid).snapshots().map((snap) {
      final list = _toList(snap);
      list.sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );
      return list;
    });
  }

  Stream<List<ApplicationItem>> watchAssignedTo(String staffId) {
    return _apps
        .where('assignedStaffId', isEqualTo: staffId)
        .snapshots()
        .map(_toList);
  }

  /// Admin only.
  Stream<List<ApplicationItem>> watchAll() {
    return _apps.snapshots().map((snap) {
      final list = _toList(snap);
      list.sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );
      return list;
    });
  }

  Stream<ApplicationItem?> watchOne(String id) {
    return _apps.doc(id).snapshots().map((s) {
      final data = s.data();
      return data == null ? null : ApplicationItem.fromMap(s.id, data);
    });
  }

  // ---------------- creating ----------------

  /// Unique, readable id such as SS-20261128-K7M2QX.
  static String generateId() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final code = List.generate(
      6,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
    return 'SS-${DateFormat('yyyyMMdd').format(DateTime.now())}-$code';
  }

  /// Simple default priority (must match the Firestore rules):
  /// passport = High, PAN = Low, everything else = Medium.
  static ApplicationPriority priorityFor(ServiceCategory category) {
    switch (category) {
      case ServiceCategory.passport:
        return ApplicationPriority.high;
      case ServiceCategory.pan:
        return ApplicationPriority.low;
      default:
        return ApplicationPriority.medium;
    }
  }

  /// Creates a new DRAFT application and returns its id.
  Future<String> createDraft({
    required AppUser customer,
    required ServiceItem service,
    required Map<String, String> kycSnapshot,
  }) async {
    final id = generateId();
    await _apps.doc(id).set({
      'applicationId': id,
      'customerId': customer.uid,
      'customerName': customer.fullName,
      'customerEmail': customer.email,
      'customerPhone': customer.phoneNumber,
      'serviceId': service.serviceId,
      'serviceName': service.title,
      'categoryId': service.category.id,
      'requiredDocuments': service.requiredDocuments,
      'governmentFee': service.governmentFee,
      'serviceFee': service.serviceFee,
      'additionalCharges': service.additionalCharges,
      'applicationData': <String, dynamic>{},
      'kycSnapshot': kycSnapshot,
      'milestone': 'submitted',
      'paymentStatus': 'unpaid',
      'preparedForm': <String, dynamic>{},
      'draftFormPath': null,
      'draftFormName': null,
      'draftFormStatus': 'none',
      'draftFormRemark': '',
      'status': ApplicationStatus.draft.id,
      'priority': priorityFor(service.category).id,
      'assignedStaffId': null,
      'assignedStaffName': null,
      'createdAt': FieldValue.serverTimestamp(),
      'submittedAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return id;
  }

  /// Saves the form answers of a draft (US-32: save as draft).
  Future<void> saveDraftData(String id, Map<String, dynamic> data) {
    return _apps.doc(id).update({
      'applicationData': data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------- customer: send back after re-upload (US-17) ----------------

  /// After re-uploading rejected files, the customer sends the application
  /// back to staff: documents_required -> under_review.
  Future<void> sendBackForReview(String applicationId) {
    return _apps.doc(applicationId).update({
      'status': ApplicationStatus.underReview.id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------------- staff status updates ----------------

  /// A staff member moves an application to the next status.
  /// When it leaves "active work", their workload count goes down by one.
  Future<void> updateStatus({
    required String applicationId,
    required String staffId,
    required ApplicationStatus next,
    String? remarks,
    Map<String, Object?>? extra,
  }) async {
    final appRef = _apps.doc(applicationId);
    final staffRef = _db
        .collection(AppConstants.staffWorkloadCollection)
        .doc(staffId);

    try {
      await _db.runTransaction<void>((tx) async {
        final appSnap = await tx.get(appRef);
        final data = appSnap.data();
         if (data == null) {
          throw const ApplicationFailure('Application not found.');
        }

        if (data['assignedStaffId'] != staffId) {
          throw const ApplicationFailure(
            'You are not authorized to access this application.',
          );
        }
        if (data['assignedStaffId'] != staffId) {
          throw const ApplicationFailure(
            'This application is not assigned to you.',
          );
        }

        final current = ApplicationStatus.fromId(data['status'] as String?);
        if (!current.staffNext.contains(next)) {
          throw const ApplicationFailure(
            'That status change is not allowed from the current status.',
          );
        }

        final staffSnap = await tx.get(staffRef);

        tx.update(appRef, {
          'status': next.id,
          'updatedAt': FieldValue.serverTimestamp(),
          if (remarks != null && remarks.trim().isNotEmpty)
            'staffRemarks': remarks.trim(),
          ...?extra,
        });

        if (current.isActiveWork && !next.isActiveWork && staffSnap.exists) {
          final count =
              (staffSnap.data()?['activeApplicationCount'] as num?)?.toInt() ??
              0;
          if (count > 0) {
            tx.update(staffRef, {'activeApplicationCount': count - 1});
          }
        }
      });
    } on ApplicationFailure {
      rethrow;
    } on FirebaseException {
      throw const ApplicationFailure(
        'Could not update the status. Please try again.',
      );
    }
  }
}
