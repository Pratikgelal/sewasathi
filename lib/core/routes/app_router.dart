import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/access_control/guards/route_guard.dart';
import '../../features/access_control/providers/access_providers.dart';
import '../../features/access_control/screens/access_denied_screen.dart';
import '../../features/admin_dashboard/screens/admin_application_details_screen.dart';
import '../../features/admin_dashboard/screens/admin_shell.dart';
import '../../features/admin_dashboard/screens/catalog_admin_screen.dart';
import '../../features/admin_dashboard/screens/customer_detail_screen.dart';
import '../../features/admin_dashboard/screens/service_editor_screen.dart';
import '../../features/admin_dashboard/screens/pending_assignment_screen.dart';
import '../../features/admin_dashboard/screens/workload_screen.dart';
import '../../features/analytics/screens/analytics_screen.dart';
import '../../features/audit/screens/audit_log_screen.dart';
import '../../features/admin_dashboard/screens/promo_codes_screen.dart';
import '../../features/payment/screens/payment_screen.dart';
import '../../features/payment/screens/receipt_screen.dart';
import '../../features/application_intake/screens/application_form_screen.dart';
import '../../features/application_intake/screens/application_review_screen.dart';
import '../../features/application_intake/screens/application_tracking_screen.dart';
import '../../features/application_intake/screens/submission_success_screen.dart';
import '../../features/authentication/providers/auth_providers.dart';
import '../../features/authentication/screens/forgot_password_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/register_screen.dart';
import '../../features/authentication/screens/splash_screen.dart';
import '../../features/customer_dashboard/screens/customer_shell.dart';
import '../../features/document_upload/screens/document_upload_screen.dart';
import '../../features/kyc/screens/kyc_screen.dart';
import '../../features/service_catalog/screens/service_detail_screen.dart';
import '../../features/staff_dashboard/screens/staff_shell.dart';
import '../../features/staff_queue/screens/staff_application_details_screen.dart';

/// Route paths in one place so we never mistype a string.
/// Each role's pages live under its own prefix (/customer, /staff, /admin),
/// which is what the route guard checks.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String accessDenied = '/access-denied';

  static const String customerHome = '/customer';
  static const String staffHome = '/staff';
  static const String adminHome = '/admin';

  // Customer
  static const String kyc = '/customer/kyc';
  static String serviceDetail(String serviceId) =>
      '$customerHome/service/$serviceId';
  static String applyForm(String id) => '$customerHome/apply/$id';
  static String applyDocuments(String id) => '${applyForm(id)}/documents';
  static String applyReview(String id) => '${applyForm(id)}/review';
  static String applyDone(String id) => '${applyForm(id)}/done';
  static String pay(String id) => '$customerHome/pay/$id';
  static String receipt(String id) => '$customerHome/receipt/$id';
  static String applicationTracking(String id) =>
      '$customerHome/application/$id';

  // Staff
  static String staffApplication(String id) => '$staffHome/application/$id';

  // Admin
  static const String adminPending = '/admin/pending';
  static const String adminWorkload = '/admin/workload';
  static const String adminCatalog = '/admin/catalog';
  static const String adminAnalytics = '/admin/analytics';
  static const String adminAudit = '/admin/audit';
  static const String adminPromos = '/admin/promos';
  static String adminServiceEdit(String id) => '/admin/catalog/edit/$id';
  static String adminApplication(String id) => '$adminHome/application/$id';
  static String adminCustomer(String uid) => '$adminHome/customer/$uid';
}

/// Makes GoRouter re-run its redirect when login, role or the
/// registration flag changes.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authStateProvider, (previous, next) => notifyListeners());
    ref.listen(userProfileProvider, (previous, next) => notifyListeners());
    ref.listen(
      registrationInProgressProvider,
      (previous, next) => notifyListeners(),
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) => RouteGuard.redirect(
      location: state.matchedLocation,
      auth: ref.read(authStateProvider),
      profile: ref.read(userProfileProvider),
      registering: ref.read(registrationInProgressProvider),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.accessDenied,
        builder: (context, state) => const AccessDeniedScreen(),
      ),

      // ---------------- customer ----------------
      GoRoute(
        path: AppRoutes.customerHome,
        builder: (context, state) => const CustomerShell(),
        routes: [
          GoRoute(path: 'kyc', builder: (context, state) => const KycScreen()),
          GoRoute(
            path: 'service/:serviceId',
            builder: (context, state) => ServiceDetailScreen(
              serviceId: state.pathParameters['serviceId']!,
            ),
          ),
          GoRoute(
            path: 'apply/:applicationId',
            builder: (context, state) => ApplicationFormScreen(
              applicationId: state.pathParameters['applicationId']!,
            ),
            routes: [
              GoRoute(
                path: 'documents',
                builder: (context, state) => DocumentUploadScreen(
                  applicationId: state.pathParameters['applicationId']!,
                ),
              ),
              GoRoute(
                path: 'review',
                builder: (context, state) => ApplicationReviewScreen(
                  applicationId: state.pathParameters['applicationId']!,
                ),
              ),
              GoRoute(
                path: 'done',
                builder: (context, state) => SubmissionSuccessScreen(
                  applicationId: state.pathParameters['applicationId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'pay/:applicationId',
            builder: (context, state) => PaymentScreen(
              applicationId: state.pathParameters['applicationId']!,
            ),
          ),
          GoRoute(
            path: 'receipt/:applicationId',
            builder: (context, state) => ReceiptScreen(
              applicationId: state.pathParameters['applicationId']!,
            ),
          ),
          GoRoute(
            path: 'application/:applicationId',
            builder: (context, state) => ApplicationTrackingScreen(
              applicationId: state.pathParameters['applicationId']!,
            ),
          ),
        ],
      ),

      // ---------------- staff ----------------
      GoRoute(
        path: AppRoutes.staffHome,
        builder: (context, state) => const StaffShell(),
        routes: [
          GoRoute(
            path: 'application/:applicationId',
            builder: (context, state) => StaffApplicationDetailsScreen(
              applicationId: state.pathParameters['applicationId']!,
            ),
          ),
        ],
      ),

      // ---------------- admin ----------------
      GoRoute(
        path: AppRoutes.adminHome,
        builder: (context, state) => const AdminShell(),
        routes: [
          GoRoute(
            path: 'pending',
            builder: (context, state) => const PendingAssignmentScreen(),
          ),
          GoRoute(
            path: 'catalog',
            builder: (context, state) => const CatalogAdminScreen(),
            routes: [
              GoRoute(
                path: 'edit/:serviceId',
                builder: (context, state) => ServiceEditorScreen(
                  serviceId: state.pathParameters['serviceId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'analytics',
            builder: (context, state) => const AnalyticsScreen(),
          ),
          GoRoute(
            path: 'audit',
            builder: (context, state) => const AuditLogScreen(),
          ),
          GoRoute(
            path: 'promos',
            builder: (context, state) => const PromoCodesScreen(),
          ),
          GoRoute(
            path: 'workload',
            builder: (context, state) => const WorkloadScreen(),
          ),
          GoRoute(
            path: 'application/:applicationId',
            builder: (context, state) => AdminApplicationDetailsScreen(
              applicationId: state.pathParameters['applicationId']!,
            ),
          ),
          GoRoute(
            path: 'customer/:uid',
            builder: (context, state) =>
                CustomerDetailScreen(uid: state.pathParameters['uid']!),
          ),
        ],
      ),
    ],
  );
});
