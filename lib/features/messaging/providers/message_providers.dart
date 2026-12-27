import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/auth_providers.dart';
import '../models/chat_message.dart';
import '../services/message_service.dart';

final messageServiceProvider = Provider<MessageService>(
  (ref) => MessageService(ref.watch(firestoreProvider)),
);

final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>((ref, id) {
      return ref.watch(messageServiceProvider).watch(id);
    });
