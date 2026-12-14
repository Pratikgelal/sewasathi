import 'application_document.dart';

class DocumentRules {
  DocumentRules._();

  /// True when every REQUIRED document (slot_0 ... slot_n-1) exists and
  /// was verified by staff. The optional extra file is not counted.
  static bool allRequiredVerified(
    int requiredCount,
    List<ApplicationDocument> docs,
  ) {
    if (requiredCount == 0) return false;
    for (var i = 0; i < requiredCount; i++) {
      final doc = docs.where((d) => d.slotKey == 'slot_$i').firstOrNull;
      if (doc == null || !doc.isVerified) return false;
    }
    return true;
  }
}
