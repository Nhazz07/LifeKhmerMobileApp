import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../data/health_repository.dart';
import '../domain/health_measurement.dart';

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  MeasurementType? _selectedType;

  Future<void> _deleteMeasurement(HealthMeasurement item) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.healthDeleteTitle),
        content: Text(l10n.healthDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(healthRepositoryProvider).delete(item.id);
      ref.invalidate(healthMeasurementsProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (mounted) showAppSnackBar(context, l10n.commonSuccess);
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, l10n.messageFor(error), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final measurements = ref.watch(healthMeasurementsProvider);
    return Scaffold(
      body: SafeArea(
        child: measurements.when(
          loading: () => LoadingView(message: l10n.commonLoading),
          error: (error, _) => Column(
            children: [
              AppPageHeader(
                title: l10n.healthTitle,
                subtitle: l10n.healthTrendSubtitle,
              ),
              Expanded(
                child: ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(healthMeasurementsProvider),
                ),
              ),
            ],
          ),
          data: (items) {
            final latestByType = <MeasurementType, HealthMeasurement>{};
            for (final item in items) {
              latestByType.putIfAbsent(item.type, () => item);
            }
            final availableTypes = latestByType.keys.toList();
            final selectedType =
                _selectedType != null && latestByType.containsKey(_selectedType)
                ? _selectedType!
                : (availableTypes.isNotEmpty ? availableTypes.first : null);

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(healthMeasurementsProvider);
                await ref.read(healthMeasurementsProvider.future);
              },
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  AppPageHeader(
                    title: l10n.healthTitle,
                    subtitle: l10n.healthTrendSubtitle,
                    trailing: IconButton.filled(
                      tooltip: l10n.healthAddMeasurement,
                      onPressed: () => context.push('/health/add'),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (latestByType.isNotEmpty) ...[
                          SectionHeader(title: l10n.healthLatest),
                          const SizedBox(height: 10),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 1.4,
                                ),
                            itemCount: latestByType.length,
                            itemBuilder: (context, index) {
                              final item = latestByType.values.elementAt(index);
                              return _LatestMeasurementCard(item: item);
                            },
                          ),
                          const SizedBox(height: 20),
                          AppCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l10n.healthTrend,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    if (availableTypes.length > 1)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: scheme.surfaceContainer,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: DropdownButton<MeasurementType>(
                                          value: selectedType,
                                          isDense: true,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                color: scheme.onSurface,
                                                fontWeight: FontWeight.w700,
                                              ),
                                          icon: Icon(
                                            Icons.expand_more_rounded,
                                            size: 20,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                          underline: const SizedBox.shrink(),
                                          items: availableTypes
                                              .map(
                                                (type) => DropdownMenuItem(
                                                  value: type,
                                                  child: Text(
                                                    l10n.measurementTypeName(
                                                      type,
                                                    ),
                                                  ),
                                                ),
                                              )
                                              .toList(),
                                          onChanged: (value) => setState(
                                            () => _selectedType = value,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _TrendChart(
                                  measurements: items
                                      .where(
                                        (item) => item.type == selectedType,
                                      )
                                      .toList(),
                                  type: selectedType,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ] else
                          const SizedBox(height: 4),
                        SectionHeader(title: l10n.healthHistory),
                        const SizedBox(height: 10),
                        if (items.isEmpty)
                          AppCard(
                            padding: EdgeInsets.zero,
                            child: EmptyState(
                              icon: Icons.monitor_heart_outlined,
                              title: l10n.healthHistoryEmpty,
                              message: l10n.healthTrendSubtitle,
                            ),
                          )
                        else
                          AppCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < items.length; i++) ...[
                                  _MeasurementRow(
                                    item: items[i],
                                    onDelete: () =>
                                        _deleteMeasurement(items[i]),
                                  ),
                                  if (i != items.length - 1)
                                    const Divider(height: 1),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LatestMeasurementCard extends StatelessWidget {
  const _LatestMeasurementCard({required this.item});

  final HealthMeasurement item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = _colorForType(item.type, scheme);
    final value =
        item.type == MeasurementType.bloodPressure &&
            item.secondaryValue != null
        ? '${item.value.toStringAsFixed(0)}/${item.secondaryValue!.toStringAsFixed(0)} ${item.unit}'
        : '${item.value.toStringAsFixed(1)} ${item.unit}';
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              AppIconBadge(
                icon: _iconForType(item.type),
                color: color,
                size: 28,
                iconSize: 15,
                radius: 9,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  l10n.measurementTypeName(item.type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            formatDate(item.recordedAt),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MeasurementRow extends StatelessWidget {
  const _MeasurementRow({required this.item, required this.onDelete});

  final HealthMeasurement item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value =
        item.type == MeasurementType.bloodPressure &&
            item.secondaryValue != null
        ? '${item.value.toStringAsFixed(0)}/${item.secondaryValue!.toStringAsFixed(0)} ${item.unit}'
        : '${item.value.toStringAsFixed(1)} ${item.unit}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            icon: _iconForType(item.type),
            color: _colorForType(item.type, scheme),
            size: 40,
            iconSize: 20,
            radius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.measurementTypeName(item.type),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      value,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${l10n.healthRecordedAt}: ${formatDateTime(item.recordedAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(item.notes!, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 34,
            height: 34,
            child: IconButton(
              tooltip: l10n.commonDelete,
              onPressed: onDelete,
              padding: EdgeInsets.zero,
              iconSize: 19,
              style: IconButton.styleFrom(foregroundColor: scheme.error),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.measurements, required this.type});

  final List<HealthMeasurement> measurements;
  final MeasurementType? type;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (measurements.isEmpty || type == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            l10n.healthNoChartData,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final points = measurements.toList()
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final recent = points.length > 10
        ? points.sublist(points.length - 10)
        : points;
    final spots = <FlSpot>[];
    for (var i = 0; i < recent.length; i++) {
      spots.add(FlSpot(i.toDouble(), recent[i].value));
    }
    final values = recent.map((e) => e.value).toList();
    var minY = values.reduce((a, b) => a < b ? a : b);
    var maxY = values.reduce((a, b) => a > b ? a : b);
    if (minY == maxY) {
      minY -= 1;
      maxY += 1;
    } else {
      final padding = (maxY - minY) * 0.15;
      minY -= padding;
      maxY += padding;
    }

    return SizedBox(
      height: 210,
      child: LineChart(
        LineChartData(
          minY: minY < 0 ? 0 : minY,
          maxY: maxY,
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: scheme.primary,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) =>
                    FlDotCirclePainter(
                      radius: 3.5,
                      color: scheme.surface,
                      strokeWidth: 2.5,
                      strokeColor: scheme.primary,
                    ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.primary.withValues(alpha: 0.22),
                    scheme.primary.withValues(alpha: 0.01),
                  ],
                ),
              ),
            ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) => Text(
                  value.toStringAsFixed(0),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if (index < 0 ||
                      index >= recent.length ||
                      (recent.length > 6 && index.isOdd)) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat('M/d').format(recent[index].recordedAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }
}

IconData _iconForType(MeasurementType type) => switch (type) {
  MeasurementType.weight => Icons.monitor_weight_outlined,
  MeasurementType.height => Icons.height_rounded,
  MeasurementType.bloodPressure => Icons.favorite_border_rounded,
  MeasurementType.heartRate => Icons.monitor_heart_outlined,
  MeasurementType.temperature => Icons.thermostat_outlined,
  MeasurementType.other => Icons.straighten_rounded,
};

Color _colorForType(MeasurementType type, ColorScheme scheme) => switch (type) {
  MeasurementType.weight => scheme.primary,
  MeasurementType.height => AppColors.blue,
  MeasurementType.bloodPressure => AppColors.coral,
  MeasurementType.heartRate => AppColors.rose,
  MeasurementType.temperature => AppColors.amber,
  MeasurementType.other => AppColors.violet,
};
