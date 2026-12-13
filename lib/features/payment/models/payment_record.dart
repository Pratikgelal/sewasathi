import 'package:cloud_firestore/cloud_firestore.dart';

/// One online payment, stored at payments/{applicationId}.
class PaymentRecord {
  const PaymentRecord({
    required this.applicationId,
    required this.customerId,
    required this.customerName,
    required this.serviceName,
    required this.method,
    required this.governmentFee,
    required this.serviceFee,
    required this.additionalCharges,
    required this.discount,
    required this.promoCode,
    required this.amount,
    required this.reference,
    required this.testMode,
    this.paidAt,
  });

  final String applicationId;
  final String customerId;
  final String customerName;
  final String serviceName;

  /// 'esewa' or 'khalti' (the only two methods offered).
  final String method;
  final int governmentFee;
  final int serviceFee;
  final int additionalCharges;
  final int discount;
  final String promoCode;
  final int amount;
  final String reference;

  /// True while payments are simulated (no real money moves).
  final bool testMode;
  final DateTime? paidAt;

  String get methodLabel => method == 'khalti' ? 'Khalti' : 'eSewa';

  static PaymentRecord fromMap(Map<String, dynamic> m) {
    int n(Object? v) => v is num ? v.toInt() : 0;
    final paid = m['paidAt'];
    return PaymentRecord(
      applicationId: m['applicationId'] as String? ?? '',
      customerId: m['customerId'] as String? ?? '',
      customerName: m['customerName'] as String? ?? '',
      serviceName: m['serviceName'] as String? ?? '',
      method: m['method'] as String? ?? 'esewa',
      governmentFee: n(m['governmentFee']),
      serviceFee: n(m['serviceFee']),
      additionalCharges: n(m['additionalCharges']),
      discount: n(m['discount']),
      promoCode: m['promoCode'] as String? ?? '',
      amount: n(m['amount']),
      reference: m['reference'] as String? ?? '',
      testMode: m['testMode'] as bool? ?? true,
      paidAt: paid is Timestamp ? paid.toDate() : null,
    );
  }
}

/// A promo code, stored at promo_codes/{CODE} (US-50).
class PromoCode {
  const PromoCode({
    required this.code,
    required this.kind,
    required this.value,
    required this.active,
    this.label = '',
  });

  final String code;

  /// 'percent' (value = 1..100) or 'fixed' (value = NPR).
  final String kind;
  final int value;
  final bool active;
  final String label;

  /// The discount applies to the SewaSathi service fee only.
  int discountFor(int serviceFee) {
    final raw = kind == 'percent' ? (serviceFee * value) ~/ 100 : value;
    return raw.clamp(0, serviceFee);
  }

  static PromoCode fromMap(String id, Map<String, dynamic> m) => PromoCode(
    code: id,
    kind: m['kind'] as String? ?? 'percent',
    value: (m['value'] as num?)?.toInt() ?? 0,
    active: m['active'] as bool? ?? false,
    label: m['label'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'kind': kind,
    'value': value,
    'active': active,
    'label': label,
  };
}

class PromoResult {
  const PromoResult({
    required this.code,
    required this.discount,
    required this.label,
  });

  final String code;
  final int discount;
  final String label;
}
