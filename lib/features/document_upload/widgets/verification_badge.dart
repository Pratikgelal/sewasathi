import 'package:flutter/material.dart';

import '../../../shared/widgets/pill_badge.dart';
import '../models/application_document.dart';

class VerificationBadge extends StatelessWidget {
  const VerificationBadge({super.key, required this.status});

  final DocVerification status;

  @override
  Widget build(BuildContext context) {
    return PillBadge(
      label: status.label,
      color: status.color,
      icon: status.icon,
    );
  }
}
