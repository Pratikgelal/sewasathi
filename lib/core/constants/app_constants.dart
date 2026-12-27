/// Non-visual constants: Firestore collection names, roles, limits.
class AppConstants {
  AppConstants._();

  static const String usersCollection = 'users';
  static const String servicesCollection = 'services';
  static const String applicationsCollection = 'applications';
  static const String staffWorkloadCollection = 'staff_workload';
  static const String assignmentsCollection = 'assignments';
  static const String kycCollection = 'kyc_submissions';
  static const String adminAlertsCollection = 'admin_alerts';
  static const String documentsSubcollection = 'documents';
  static const String notificationsCollection = 'notifications';
  static const String paymentsCollection = 'payments';
  static const String promoCodesCollection = 'promo_codes';
  static const String feedbackCollection = 'feedback';
  static const String auditLogsCollection = 'audit_logs';
  static const String messagesSubcollection = 'messages';

  static const String roleCustomer = 'customer';
  static const String roleStaff = 'staff';
  static const String roleAdmin = 'admin';

  // Assets
  static const String logoAsset = 'assets/images/logo.jpg';

  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB

  static const Duration splashDuration = Duration(seconds: 2);
}
