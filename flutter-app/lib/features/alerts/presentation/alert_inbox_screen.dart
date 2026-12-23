import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/route_paths.dart';
import '../../../domain/alert_inbox_item.dart';
import '../../../shared/app_colors.dart';
import '../../../shared/panel_card.dart';
import '../../locations/state/location_state.dart';
import '../state/inbox_state.dart';

const _inboxLoadErrorMessage =
    'Unable to load alerts right now. Pull to refresh and try again.';
final _sentAtFormat = DateFormat('EEE, MMM d h:mm a');

class AlertInboxScreen extends ConsumerWidget {
  const AlertInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inboxAsync = ref.watch(inboxProvider);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(inboxProvider);
          await ref.read(inboxProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
          children: <Widget>[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Alert Inbox',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap an alert to jump to a resort forecast.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            inboxAsync.when(
              data: (payload) {
                if (payload.items.isEmpty) {
                  return PanelCard(
                    child: Text(
                      'No alerts yet.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  );
                }

                return Column(
                  children: payload.items
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _InboxItemCard(item: item),
                        ),
                      )
                      .toList(growable: false),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stack) {
                debugPrint('Failed loading inbox alerts: $error');
                return const PanelCard(child: Text(_inboxLoadErrorMessage));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InboxItemCard extends ConsumerWidget {
  const _InboxItemCard({required this.item});

  final AlertInboxItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sentAt = _sentAtFormat.format(item.sentAt.toLocal());
    final title = Text(
      item.title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
    final sentAtText = Text(
      sentAt,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
    );

    return PanelCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          showModalBottomSheet<void>(
            context: context,
            backgroundColor: const Color.fromRGBO(7, 15, 31, 1),
            useSafeArea: true,
            builder: (context) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.body,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    ...item.resorts.map(
                      (resort) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(resort.locationLabel),
                        subtitle: Text(
                          resort.days.map((day) => day.dayKey).join(', '),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        trailing: const Icon(CupertinoIcons.chevron_right),
                        onTap: () async {
                          await ref
                              .read(selectedLocationControllerProvider.notifier)
                              .setLocation(resort.locationId);
                          if (context.mounted) {
                            context.pop();
                            context.go(AppRoutePaths.forecast);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 420) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      title,
                      const SizedBox(height: 4),
                      sentAtText,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: title),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: sentAtText,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              item.body,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: item.resorts
                  .map(
                    (resort) => Chip(
                      label: Text(
                        '${resort.locationLabel}: ${resort.days.map((day) => day.dayKey).join(', ')}',
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }
}
