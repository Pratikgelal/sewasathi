import 'service_category.dart';

/// One government service, stored in Firestore at services/{serviceId}.
/// Fees and document lists live in the database, so an admin can change
/// them without a new app release.
class ServiceItem {
  const ServiceItem({
    required this.serviceId,
    required this.title,
    required this.category,
    required this.description,
    required this.requiredDocuments,
    this.instructions = const [],
    this.importantNotes = const [],
    required this.governmentFee,
    required this.serviceFee,
    this.additionalCharges = 0,
    this.isActive = true,
    this.isIllustrative = true,
  });

  final String serviceId;
  final String title;
  final ServiceCategory category;
  final String description;
  final List<String> requiredDocuments;
  final List<String> instructions;
  final List<String> importantNotes;

  /// Whole NPR amounts.
  final int governmentFee;
  final int serviceFee;
  final int additionalCharges;

  final bool isActive;

  /// True for sample data that is NOT verified official information.
  final bool isIllustrative;

  int get totalFee => governmentFee + serviceFee + additionalCharges;

  /// Returns null when the category is unknown, so bad data is skipped.
  static ServiceItem? fromMap(String id, Map<String, dynamic> map) {
    final category = ServiceCategory.fromId(map['category'] as String?);
    if (category == null) return null;

    return ServiceItem(
      serviceId: id,
      title: map['title'] as String? ?? '',
      category: category,
      description: map['description'] as String? ?? '',
      requiredDocuments: _stringList(map['requiredDocuments']),
      instructions: _stringList(map['instructions']),
      importantNotes: _stringList(map['importantNotes']),
      governmentFee: _int(map['governmentFee']),
      serviceFee: _int(map['serviceFee']),
      additionalCharges: _int(map['additionalCharges']),
      isActive: map['isActive'] as bool? ?? true,
      isIllustrative: map['isIllustrative'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'serviceId': serviceId,
    'title': title,
    'category': category.id,
    'description': description,
    'requiredDocuments': requiredDocuments,
    'instructions': instructions,
    'importantNotes': importantNotes,
    'governmentFee': governmentFee,
    'serviceFee': serviceFee,
    'additionalCharges': additionalCharges,
    'isActive': isActive,
    'isIllustrative': isIllustrative,
  };

  static List<String> _stringList(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];

  static int _int(Object? value) => value is num ? value.toInt() : 0;
}
