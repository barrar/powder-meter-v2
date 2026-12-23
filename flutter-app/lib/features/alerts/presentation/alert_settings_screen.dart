import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/alert_rule.dart';
import '../../../domain/forecast_location.dart';
import '../../../shared/app_colors.dart';
import '../../../shared/panel_card.dart';
import '../../locations/state/location_state.dart';
import '../state/alert_rules_state.dart';

const _settingsLoadErrorMessage =
    'Unable to load alert settings right now. Please try again.';
const _ruleDeleteErrorMessage =
    'Unable to delete this rule right now. Please try again.';
const _ruleSaveErrorMessage =
    'Unable to save this rule right now. Please try again.';

class AlertSettingsScreen extends ConsumerWidget {
  const AlertSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payload = ref.watch(locationsProvider);
    final rulesAsync = ref.watch(alertRulesControllerProvider);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            PanelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Alert Settings',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Configure per-resort thresholds for snow, rain risk, wind, and lookahead.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            rulesAsync.when(
              data: (rules) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (rules.isEmpty)
                      PanelCard(
                        child: Text(
                          'No rules yet. Add your first resort alert rule.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    else
                      ...rules.map(
                        (rule) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _RuleEditorCard(
                            key: ValueKey(rule.id),
                            rule: rule,
                            locations: payload.locations,
                            onSave: (nextRule) async {
                              await ref
                                  .read(alertRulesControllerProvider.notifier)
                                  .saveRule(nextRule);
                            },
                            onDelete: () async {
                              await ref
                                  .read(alertRulesControllerProvider.notifier)
                                  .deleteRule(rule.id);
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () async {
                        if (rules.length >= payload.maxRulesPerUser) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Maximum of ${payload.maxRulesPerUser} alert rules per user.',
                              ),
                            ),
                          );
                          return;
                        }

                        final template = ref.read(newRuleTemplateProvider);
                        await ref
                            .read(alertRulesControllerProvider.notifier)
                            .saveRule(template);
                      },
                      icon: const Icon(CupertinoIcons.add),
                      label: const Text('Add Rule'),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) {
                debugPrint('Failed loading alert settings: $error');
                return const PanelCard(child: Text(_settingsLoadErrorMessage));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleEditorCard extends StatefulWidget {
  const _RuleEditorCard({
    super.key,
    required this.rule,
    required this.locations,
    required this.onSave,
    required this.onDelete,
  });

  final AlertRule rule;
  final List<ForecastLocation> locations;
  final Future<void> Function(AlertRule nextRule) onSave;
  final Future<void> Function() onDelete;

  @override
  State<_RuleEditorCard> createState() => _RuleEditorCardState();
}

class _RuleEditorCardState extends State<_RuleEditorCard> {
  late String _locationId;
  late double _minSnowInches;
  late double _maxRainProbability;
  late double _maxWindMph;
  late int _lookaheadDays;
  late bool _enabled;

  @override
  void initState() {
    super.initState();
    _syncFromRule();
  }

  @override
  void didUpdateWidget(covariant _RuleEditorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rule != oldWidget.rule) {
      _syncFromRule();
    }
  }

  void _syncFromRule() {
    _locationId = widget.rule.locationId;
    _minSnowInches = widget.rule.minSnowInches;
    _maxRainProbability = widget.rule.maxRainProbability;
    _maxWindMph = widget.rule.maxWindMph;
    _lookaheadDays = widget.rule.lookaheadDays;
    _enabled = widget.rule.enabled;
  }

  @override
  Widget build(BuildContext context) {
    final resortSelector = DropdownButtonFormField<String>(
      initialValue: _locationId,
      decoration: const InputDecoration(labelText: 'Resort'),
      items: widget.locations
          .map(
            (location) => DropdownMenuItem<String>(
              value: location.id,
              child: Text(location.label),
            ),
          )
          .toList(growable: false),
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          _locationId = value;
        });
      },
    );
    final enabledToggle = Column(
      children: <Widget>[
        const Text('Enabled'),
        Switch(
          value: _enabled,
          onChanged: (value) {
            setState(() {
              _enabled = value;
            });
          },
        ),
      ],
    );

    return PanelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 460;

              if (isWide) {
                return Row(
                  children: <Widget>[
                    Expanded(child: resortSelector),
                    const SizedBox(width: 12),
                    enabledToggle,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  resortSelector,
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerLeft, child: enabledToggle),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          _SliderInput(
            label: 'Minimum snow (in)',
            value: _minSnowInches,
            min: 0,
            max: 24,
            divisions: 48,
            onChanged: (value) => setState(() {
              _minSnowInches = value;
            }),
          ),
          _SliderInput(
            label: 'Maximum rain chance (%)',
            value: _maxRainProbability,
            min: 0,
            max: 100,
            divisions: 100,
            onChanged: (value) => setState(() {
              _maxRainProbability = value;
            }),
          ),
          _SliderInput(
            label: 'Maximum wind (mph)',
            value: _maxWindMph,
            min: 0,
            max: 80,
            divisions: 80,
            onChanged: (value) => setState(() {
              _maxWindMph = value;
            }),
          ),
          _SliderInput(
            label: 'Lookahead days',
            value: _lookaheadDays.toDouble(),
            min: 1,
            max: 7,
            divisions: 6,
            onChanged: (value) => setState(() {
              _lookaheadDays = value.round();
            }),
            valueFormatter: (value) => value.round().toString(),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                FilledButton.icon(
                  onPressed: () async {
                    final shouldDelete = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) {
                        return AlertDialog(
                          backgroundColor: const Color.fromRGBO(20, 34, 61, 1),
                          surfaceTintColor: Colors.transparent,
                          title: const Text('Delete Rule?'),
                          content: const Text(
                            'This removes the alert rule for this resort.',
                          ),
                          actions: <Widget>[
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: const Text('Delete'),
                            ),
                          ],
                        );
                      },
                    );

                    if (shouldDelete != true) {
                      return;
                    }

                    try {
                      await widget.onDelete();
                    } catch (error) {
                      debugPrint(
                        'Failed deleting rule ${widget.rule.id}: $error',
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text(_ruleDeleteErrorMessage)),
                      );
                      return;
                    }

                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Rule deleted.')),
                    );
                  },
                  icon: const Icon(CupertinoIcons.delete),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    try {
                      await widget.onSave(
                        widget.rule.copyWith(
                          locationId: _locationId,
                          minSnowInches: _minSnowInches,
                          maxRainProbability: _maxRainProbability,
                          maxWindMph: _maxWindMph,
                          lookaheadDays: _lookaheadDays,
                          enabled: _enabled,
                        ),
                      );
                    } catch (error) {
                      debugPrint(
                        'Failed saving rule ${widget.rule.id}: $error',
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text(_ruleSaveErrorMessage)),
                      );
                      return;
                    }

                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Rule saved.')),
                    );
                  },
                  child: const Text('Save Rule'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SliderInput extends StatelessWidget {
  const _SliderInput({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    this.valueFormatter,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final String Function(double value)? valueFormatter;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(label),
              Text(valueFormatter?.call(value) ?? value.toStringAsFixed(1)),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
