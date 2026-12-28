import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/section_card.dart';
import '../../application_intake/models/application_item.dart';
import '../../application_intake/providers/application_providers.dart';
import '../../audit/providers/audit_providers.dart';
import '../../notifications/providers/notification_providers.dart';
import '../models/payment_record.dart';
import '../providers/payment_providers.dart';
import '../services/payment_service.dart';

/// US-23 checkout (TEST MODE) with a promo code field (US-50).
/// Only eSewa and Khalti are offered.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.applicationId});

  final String applicationId;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  String _method = 'esewa';
  final _promoController = TextEditingController();
  PromoResult? _promo;
  bool _checking = false;
  bool _paying = false;

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  void _snack(String message, {bool error = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _applyPromo(ApplicationItem app) async {
    FocusScope.of(context).unfocus();
    setState(() => _checking = true);
    final result = await ref
        .read(paymentServiceProvider)
        .checkPromo(_promoController.text, app.serviceFee);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _promo = result;
    });
    if (result == null) {
      _snack('That code is not valid.');
    } else {
      _snack('Code applied: ${result.label}.', error: false);
    }
  }

  Future<void> _pay(ApplicationItem app) async {
    setState(() => _paying = true);
    try {
      await ref
          .read(paymentServiceProvider)
          .payTest(application: app, method: _method, promo: _promo);

      final total = app.totalFee - (_promo?.discount ?? 0);
      await ref
          .read(auditLoggerProvider)
          .log(
            action: 'payment_made',
            details: '${Helpers.formatNpr(total)} paid by $_method (test).',
            applicationId: app.applicationId,
          );
      final staffId = app.assignedStaffId;
      if (staffId != null) {
        await ref
            .read(notificationServiceProvider)
            .send(
              userId: staffId,
              title: 'Payment received',
              body:
                  '${app.customerName} paid ${Helpers.formatNpr(total)} '
                  'for ${app.applicationId}.',
              applicationId: app.applicationId,
              type: 'payment',
            );
      }
      if (mounted) {
        context.pushReplacement(AppRoutes.receipt(app.applicationId));
      }
    } on PaymentFailure catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    }catch (_) {
      if (mounted) _snack('The payment failed. Please try again.');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Widget _line(String label, String value, {bool bold = false, Color? color}) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceSm),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appAsync = ref.watch(applicationProvider(widget.applicationId));

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: appAsync.when(
        loading: () => const LoadingWidget(),
        error: (e, s) => const AppErrorWidget(
          message: 'We could not load this application.',
        ),
        data: (app) {
          if (app == null) {
            return const AppErrorWidget(message: 'Application not found.');
          }
          if (app.isPaid) {
            return Padding(
              padding: const EdgeInsets.all(AppDimensions.pagePadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 72,
                    color: AppColors.success,
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  Text(
                    'This application is already paid.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),
                  CustomButton(
                    label: 'View receipt',
                    icon: Icons.receipt_long_outlined,
                    onPressed: () => context.pushReplacement(
                      AppRoutes.receipt(app.applicationId),
                    ),
                  ),
                ],
              ),
            );
          }

          final discount = _promo?.discount ?? 0;
          final total = app.totalFee - discount;

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.pagePadding),
            children: [
              const NoticeCard(
                message:
                    'TEST MODE: this is a practice payment. No real money '
                    'is charged and eSewa / Khalti are not contacted.',
                icon: Icons.science_outlined,
                color: AppColors.warning,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              SectionCard(
                title: 'Order summary',
                children: [
                  Text(app.serviceName, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppDimensions.spaceSm),
                  _line(
                    'Official government fee',
                    Helpers.formatNpr(app.governmentFee),
                  ),
                  _line(
                    'SewaSathi service fee',
                    Helpers.formatNpr(app.serviceFee),
                  ),
                  _line(
                    'Additional charges',
                    Helpers.formatNpr(app.additionalCharges),
                  ),
                  if (discount > 0)
                    _line(
                      'Promo ${_promo!.code}',
                      '- ${Helpers.formatNpr(discount)}',
                      color: AppColors.success,
                    ),
                  const Divider(),
                  _line('Total to pay', Helpers.formatNpr(total), bold: true),
                ],
              ),
              SectionCard(
                title: 'Promo code',
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promoController,
                          textCapitalization: TextCapitalization.characters,
                          style: theme.textTheme.bodyLarge,
                          decoration: const InputDecoration(
                            hintText: 'e.g. STUDENT10',
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spaceSm),
                      SizedBox(
                        width: 110,
                        child: CustomButton(
                          label: 'Apply',
                          isLoading: _checking,
                          isOutlined: true,
                          onPressed: () => _applyPromo(app),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'A code lowers the SewaSathi service fee.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
              SectionCard(
                title: 'Pay with',
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'esewa',
                        label: Text('eSewa'),
                        icon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      ButtonSegment(
                        value: 'khalti',
                        label: Text('Khalti'),
                        icon: Icon(Icons.account_balance_wallet),
                      ),
                    ],
                    selected: {_method},
                    onSelectionChanged: _paying
                        ? null
                        : (s) => setState(() => _method = s.first),
                  ),
                ],
              ),
              CustomButton(
                label:
                    'Pay ${Helpers.formatNpr(total)} with ${_method == 'khalti' ? 'Khalti' : 'eSewa'}',
                icon: Icons.lock_outline,
                isLoading: _paying,
                onPressed: () => _pay(app),
              ),
              const SizedBox(height: AppDimensions.spaceLg),
            ],
          );
        },
      ),
    );
  }
}
