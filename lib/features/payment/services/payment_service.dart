import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../application_intake/models/application_item.dart';
import '../models/payment_record.dart';

class PaymentFailure implements Exception {
  const PaymentFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// US-23 / US-50.
///
/// TEST MODE: the "gateway" is simulated. No money moves and no eSewa or
/// Khalti server is called. A real integration needs merchant credentials
/// and a SERVER that verifies every payment with the gateway; a phone must
/// never be trusted to say "I paid". Only eSewa and Khalti are offered.
class PaymentService {
  PaymentService(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _payments =>
      _db.collection(AppConstants.paymentsCollection);
  CollectionReference<Map<String, dynamic>> get _promos =>
      _db.collection(AppConstants.promoCodesCollection);

  Stream<PaymentRecord?> watchPayment(String applicationId) {
    return _payments.doc(applicationId).snapshots().map((s) {
      final data = s.data();
      return data == null ? null : PaymentRecord.fromMap(data);
    });
  }

  /// Admin: every payment.
  Stream<List<PaymentRecord>> watchAll() {
    return _payments.snapshots().map(
      (snap) => snap.docs.map((d) => PaymentRecord.fromMap(d.data())).toList(),
    );
  }

  // ---------------- promo codes ----------------

  /// Returns null when the code does not exist or is switched off.
  Future<PromoResult?> checkPromo(String rawCode, int serviceFee) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return null;
    try {
      final snap = await _promos.doc(code).get();
      final data = snap.data();
      if (data == null) return null;
      final promo = PromoCode.fromMap(snap.id, data);
      if (!promo.active) return null;
      final discount = promo.discountFor(serviceFee);
      if (discount <= 0) return null;
      return PromoResult(
        code: promo.code,
        discount: discount,
        label: promo.label.isEmpty ? promo.code : promo.label,
      );
    } catch (_) {
      return null;
    }
  }

  Stream<List<PromoCode>> watchPromos() {
    return _promos.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => PromoCode.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) => a.code.compareTo(b.code));
      return list;
    });
  }

  Future<void> savePromo(PromoCode promo) =>
      _promos.doc(promo.code.trim().toUpperCase()).set(promo.toMap());

  Future<void> setPromoActive(String code, bool active) =>
      _promos.doc(code).update({'active': active});

  // ---------------- paying ----------------

  static String _reference(String method) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final code = List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
    return 'TEST-${method.toUpperCase()}-$code';
  }

  /// Simulated payment. Saves the payment and marks the application paid in
  /// ONE batch, so they can never disagree.
  Future<PaymentRecord> payTest({
    required ApplicationItem application,
    required String method,
    PromoResult? promo,
  }) async {
    // Pretend to talk to the gateway.
    await Future<void>.delayed(const Duration(seconds: 2));

    final discount = promo?.discount ?? 0;
    final amount = application.totalFee - discount;
    final reference = _reference(method);

    final batch = _db.batch();
    batch.set(_payments.doc(application.applicationId), {
      'applicationId': application.applicationId,
      'customerId': application.customerId,
      'customerName': application.customerName,
      'serviceName': application.serviceName,
      'method': method,
      'governmentFee': application.governmentFee,
      'serviceFee': application.serviceFee,
      'additionalCharges': application.additionalCharges,
      'discount': discount,
      'promoCode': promo?.code ?? '',
      'amount': amount,
      'reference': reference,
      'status': 'paid',
      'testMode': true,
      'paidAt': FieldValue.serverTimestamp(),
    });
    batch.update(
      _db
          .collection(AppConstants.applicationsCollection)
          .doc(application.applicationId),
      {
        'paymentStatus': 'paid',
        'paidAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
    );

    try {
      await batch.commit();
    } on FirebaseException {
      throw const PaymentFailure(
        'The payment could not be saved. Please try again.',
      );
    }

    return PaymentRecord(
      applicationId: application.applicationId,
      customerId: application.customerId,
      customerName: application.customerName,
      serviceName: application.serviceName,
      method: method,
      governmentFee: application.governmentFee,
      serviceFee: application.serviceFee,
      additionalCharges: application.additionalCharges,
      discount: discount,
      promoCode: promo?.code ?? '',
      amount: amount,
      reference: reference,
      testMode: true,
      paidAt: DateTime.now(),
    );
  }
}
