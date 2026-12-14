import 'package:flutter/material.dart';

import '../../../shared/widgets/pill_badge.dart';
import '../models/application_status.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    return PillBadge(
      label: status.label,
      color: status.color,
      icon: status.icon,
    );
  }
}

class PriorityBadge extends StatelessWidget {
  const PriorityBadge({super.key, required this.priority});

  final ApplicationPriority priority;

  @override
  Widget build(BuildContext context) {
    return PillBadge(
      label: '${priority.label} priority',
      color: priority.color,
      icon: Icons.flag_outlined,
    );
  }
}
