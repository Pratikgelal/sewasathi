import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/info_row.dart';
import '../../../shared/widgets/section_card.dart';
import '../../document_preview/screens/document_preview_screen.dart';
import '../models/kyc_schema.dart';
import '../models/kyc_submission.dart';

/// Shows EVERY KYC detail and document. Used by the customer (read-only
/// status view) and by the admin review screen.
class KycDetailsView extends StatelessWidget {
  const KycDetailsView({super.key, required this.kyc});

  final KycSubmission kyc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final section in KycSchema.sections)
          SectionCard(
            title: section,
            children: [
              for (final f in KycSchema.fields.where(
                (f) => f.section == section,
              ))
                InfoRow(label: f.label, value: kyc.field(f.key)),
            ],
          ),
        SectionCard(
          title: 'KYC documents',
          children: [
            for (final d in KycSchema.documents)
              Builder(
                builder: (context) {
                  final path = kyc.documentPaths[d.key] ?? '';
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      path.toLowerCase().endsWith('.pdf')
                          ? Icons.picture_as_pdf_outlined
                          : Icons.image_outlined,
                      color: path.isEmpty
                          ? AppColors.textSecondary
                          : AppColors.primary,
                      size: 32,
                    ),
                    title: Text(d.label, style: theme.textTheme.titleMedium),
                    subtitle: Text(
                      path.isEmpty ? 'Not uploaded' : 'Uploaded',
                      style: theme.textTheme.bodyMedium,
                    ),
                    trailing: path.isEmpty
                        ? null
                        : TextButton(
                            onPressed: () => openDocumentPreview(
                              context,
                              storagePath: path,
                              fileName: d.label,
                            ),
                            child: const Text('Preview'),
                          ),
                  );
                },
              ),
          ],
        ),
      ],
    );
  }
}
