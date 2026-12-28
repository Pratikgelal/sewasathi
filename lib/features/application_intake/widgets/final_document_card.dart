import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../shared/widgets/notice_card.dart';
import '../../../shared/widgets/section_card.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../models/application_item.dart';

/// US-30: the customer opens the finished certificate / slip.
class FinalDocumentCard extends StatelessWidget {
  const FinalDocumentCard({super.key, required this.application});

  final ApplicationItem application;

  @override
  Widget build(BuildContext context) {
    if (!application.hasFinalDocument) return const SizedBox.shrink();

    return SectionCard(
      title: 'Your finished document',
      children: [
        const NoticeCard(
          message: 'Your request is complete. Your document is ready.',
          icon: Icons.task_alt,
          color: AppColors.success,
        ),
        const SizedBox(height: 16),
        CustomButton(
          label: 'Open my document',
          icon: Icons.description_outlined,
          onPressed: () => openDocumentPreview(
            context,
            storagePath: application.finalDocumentPath ?? '',
            fileName: application.finalDocumentName ?? 'Finished document',
          ),
        ),
      ],
    );
  }
}
