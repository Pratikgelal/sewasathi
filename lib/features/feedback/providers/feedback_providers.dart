import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../models/feedback_entry.dart';
import '../services/feedback_service.dart';

final feedbackServiceProvider = Provider<FeedbackService>(
  (ref) => FeedbackService(ref.watch(firestoreProvider)),
);

final feedbackProvider = StreamProvider.autoDispose
    .family<FeedbackEntry?, String>((ref, id) {
      return ref.watch(feedbackServiceProvider).watchFor(id);
    });

final allFeedbackProvider = StreamProvider.autoDispose<List<FeedbackEntry>>(
  (ref) => ref.watch(feedbackServiceProvider).watchAll(),
);
