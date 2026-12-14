import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../models/payment_record.dart';
import '../services/payment_service.dart';
import '../services/receipt_builder.dart';

final paymentServiceProvider = Provider<PaymentService>(
  (ref) => PaymentService(ref.watch(firestoreProvider)),
);

/// The payment of one application (null until paid).
final paymentProvider = StreamProvider.autoDispose
    .family<PaymentRecord?, String>((ref, id) {
      return ref.watch(paymentServiceProvider).watchPayment(id);
    });

/// The receipt PDF of one application, built on demand.
final receiptBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, id) async {
      final payment = await ref.watch(paymentProvider(id).future);
      if (payment == null) throw StateError('No payment found');
      return ReceiptBuilder.build(payment);
    });

/// Admin: all payments (analytics and reports).
final allPaymentsProvider = StreamProvider.autoDispose<List<PaymentRecord>>(
  (ref) => ref.watch(paymentServiceProvider).watchAll(),
);

/// Admin: all promo codes.
final promoCodesProvider = StreamProvider.autoDispose<List<PromoCode>>(
  (ref) => ref.watch(paymentServiceProvider).watchPromos(),
);
