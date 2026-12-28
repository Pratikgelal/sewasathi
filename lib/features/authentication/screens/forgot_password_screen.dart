import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../providers/auth_providers.dart';
import '../services/auth_service.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    await ref
        .read(forgotPasswordControllerProvider.notifier)
        .sendReset(_emailController.text);

    if (!mounted) return;
    final result = ref.read(forgotPasswordControllerProvider);

    if (result.hasError) {
      final error = result.error;
      final message = error is AuthFailure
          ? error.message
          : 'Something went wrong. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(forgotPasswordControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.pagePadding),
          child: _sent
              ? _buildSuccess(context)
              : _buildForm(context, isLoading),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, bool isLoading) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Forgot your password?', style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppDimensions.spaceMd),
          Text(
            'Do not worry. Follow these simple steps:',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: AppDimensions.spaceMd),
          const _StepRow(number: 1, text: 'Type your email address below.'),
          const _StepRow(
            number: 2,
            text: 'Tap "Send reset link". We email you a link.',
          ),
          const _StepRow(
            number: 3,
            text: 'Open the email and tap the link to choose a new password.',
          ),
          const _StepRow(number: 4, text: 'Come back here and log in.'),
          const SizedBox(height: AppDimensions.spaceLg),
          CustomTextField(
            label: 'Email address',
            hint: 'name@example.com',
            controller: _emailController,
            validator: Validators.email,
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            enabled: !isLoading,
          ),
          const SizedBox(height: AppDimensions.spaceLg),
          CustomButton(
            label: 'Send reset link',
            icon: Icons.send,
            isLoading: isLoading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess(BuildContext context) {
    final theme = Theme.of(context);
    final email = _emailController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppDimensions.spaceLg),
        const Icon(Icons.mark_email_read, size: 72, color: AppColors.success),
        const SizedBox(height: AppDimensions.spaceMd),
        Text(
          'Check your email',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: AppDimensions.spaceMd),
        // We do not say whether the email exists, for privacy.
        Text(
          'If $email is registered, we have sent a link to reset your '
          'password. Open the email and tap the link. '
          'Check your Spam folder if you cannot find it.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: AppDimensions.spaceXl),
        CustomButton(
          label: 'Back to log in',
          icon: Icons.login,
          onPressed: () => context.go(AppRoutes.login),
        ),
      ],
    );
  }
}

/// One numbered instruction line.
class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.primary,
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppDimensions.spaceMd),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}

