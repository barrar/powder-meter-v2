import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/alert_inbox_item.dart';

final inboxProvider = FutureProvider<AlertInboxResponse>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getInbox();
});
