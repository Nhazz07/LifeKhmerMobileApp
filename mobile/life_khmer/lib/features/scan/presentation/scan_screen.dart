import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme.dart';
import '../../../core/l10n/domain_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/network/api_failure.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../dashboard/data/dashboard_repository.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../nutrition/domain/nutrition_models.dart';
import '../data/food_analysis_repository.dart';
import '../domain/food_analysis.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _picker = ImagePicker();
  final _portionController = TextEditingController(text: '250');
  final _customNameController = TextEditingController();
  final _notesController = TextEditingController();

  Uint8List? _imageBytes;
  String? _imageName;
  String? _imageMime;
  bool _analyzing = false;
  bool _confirming = false;
  String? _error;
  FoodAnalysis? _result;
  MealType _mealType = MealType.lunch;

  @override
  void dispose() {
    _portionController.dispose();
    _customNameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _inferMime(String name, String? mime) {
    if (mime != null && mime.startsWith('image/')) return mime;
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_analyzing || _confirming) return;
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageName = picked.name;
        _imageMime = _inferMime(picked.name, picked.mimeType);
        _result = null;
        _error = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _error = context.l10n.messageFor(error));
      }
    }
  }

  Future<void> _analyze() async {
    final l10n = context.l10n;
    final bytes = _imageBytes;
    if (bytes == null || _analyzing) {
      setState(() => _error = l10n.scanImageRequired);
      return;
    }
    setState(() {
      _analyzing = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await ref
          .read(foodAnalysisRepositoryProvider)
          .analyze(
            bytes: bytes,
            filename: _imageName ?? 'food.jpg',
            mimeType: _imageMime ?? 'image/jpeg',
          );
      if (!mounted) return;
      final suggested = result.suggestedPortionGrams > 0
          ? result.suggestedPortionGrams
          : 250.0;
      _portionController.text = suggested.toStringAsFixed(0);
      _customNameController.clear();
      _notesController.clear();
      setState(() => _result = result);
    } catch (error) {
      if (!mounted) return;
      final failure = ApiFailure.from(error);
      setState(() {
        _error = failure.kind == ApiFailureKind.unavailable
            ? l10n.scanErrorConfig
            : l10n.messageFor(error);
      });
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  Future<void> _confirm() async {
    final l10n = context.l10n;
    final analysis = _result;
    if (analysis == null || _confirming) return;
    final portion = double.tryParse(
      _portionController.text.trim().replaceAll(',', '.'),
    );
    if (portion == null || portion <= 0 || portion > 5000) {
      setState(() => _error = l10n.nutritionPortionInvalid);
      return;
    }
    setState(() {
      _confirming = true;
      _error = null;
    });
    try {
      await ref
          .read(foodAnalysisRepositoryProvider)
          .confirm(
            analysisId: analysis.id,
            mealType: _mealType,
            portionGrams: portion,
            consumedAt: DateTime.now(),
            customFoodName: _customNameController.text,
            notes: _notesController.text,
          );
      ref.invalidate(dailyMealsProvider);
      ref.invalidate(dailyNutritionSummaryProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (!mounted) return;
      setState(() {
        _result = null;
        _imageBytes = null;
        _imageName = null;
        _imageMime = null;
        _error = null;
      });
      showAppSnackBar(context, l10n.scanSaveSuccess);
    } catch (error) {
      if (mounted) {
        setState(() => _error = context.l10n.messageFor(error));
      }
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  void _reset() {
    if (_analyzing || _confirming) return;
    setState(() {
      _result = null;
      _imageBytes = null;
      _imageName = null;
      _imageMime = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final result = _result;
    final busy = _analyzing || _confirming;
    final portion =
        double.tryParse(_portionController.text.trim().replaceAll(',', '.')) ??
        0;
    final basePortion = result != null && result.suggestedPortionGrams > 0
        ? result.suggestedPortionGrams
        : 250.0;
    final scale = basePortion > 0 ? portion / basePortion : 0.0;

    return Scaffold(
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            AppPageHeader(
              title: l10n.scanTitle,
              subtitle: l10n.scanSubtitle,
              trailing: result != null
                  ? TextButton(
                      onPressed: busy ? null : _reset,
                      child: Text(l10n.scanStartOver),
                    )
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_imageBytes == null) ...[
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 26,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  scheme.primary.withValues(alpha: 0.16),
                                  scheme.primary.withValues(alpha: 0.04),
                                ],
                              ),
                            ),
                            child: Icon(
                              Icons.document_scanner_outlined,
                              size: 38,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.scanChooseImage,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.scanSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: busy
                          ? null
                          : () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: Text(l10n.scanCamera),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(l10n.scanGallery),
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: busy ? null : () => context.push('/nutrition/add'),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l10n.scanAddManually),
                    ),
                  ] else ...[
                    AppCard(
                      padding: const EdgeInsets.all(8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(
                          _imageBytes!,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (result == null) ...[
                      if (_error != null) ...[
                        AppNotice(
                          icon: Icons.error_outline_rounded,
                          message: _error!,
                          color: scheme.error,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_analyzing)
                        AppCard(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              const SizedBox(
                                width: 30,
                                height: 30,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.scanAnalyzing,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        FilledButton.icon(
                          onPressed: _analyze,
                          icon: const Icon(Icons.auto_awesome_rounded),
                          label: Text(l10n.scanAnalyze),
                        ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _analyzing
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(l10n.scanChangeImage),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _analyzing
                            ? null
                            : () => context.push('/nutrition/add'),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(l10n.scanAddManually),
                      ),
                    ],
                  ],
                  if (result != null) ...[
                    const SizedBox(height: 16),
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.scanResultTitle,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_outlined,
                                      size: 15,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${(result.confidence * 100).clamp(0, 100).toStringAsFixed(0)}%',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            result.detectedFoodName,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${l10n.scanConfidence}: ${(result.confidence * 100).clamp(0, 100).toStringAsFixed(0)}%',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const Divider(height: 28),
                          Text(
                            l10n.scanEstimatedNutrition,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer.withValues(
                                alpha: 0.5,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const AppIconBadge(
                                  icon: Icons.local_fire_department_rounded,
                                  color: AppColors.amber,
                                  size: 38,
                                  iconSize: 20,
                                  radius: 12,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    l10n.nutritionCalories,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                                Text(
                                  '${(result.estimatedCalories * scale).toStringAsFixed(0)} ${l10n.commonKcal}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _NutrientTile(
                                  label: l10n.dashProtein,
                                  value:
                                      '${(result.estimatedProtein * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _NutrientTile(
                                  label: l10n.dashCarbs,
                                  value:
                                      '${(result.estimatedCarbohydrates * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                                  color: AppColors.amber,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _NutrientTile(
                                  label: l10n.nutritionSugar,
                                  value:
                                      '${(result.estimatedSugar * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                                  color: AppColors.violet,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _NutrientTile(
                                  label: l10n.dashFat,
                                  value:
                                      '${(result.estimatedFat * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                                  color: AppColors.coral,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.scanVitaminsTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (result.vitamins.isEmpty)
                            Text(
                              l10n.scanNoVitamins,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: result.vitamins
                                  .map((vitamin) => _VitaminChip(vitamin: vitamin))
                                  .toList(),
                            ),
                          const SizedBox(height: 16),
                          _RecommendationCard(
                            recommendation: result.recommendation,
                            reason: result.recommendationReason,
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.scanDisclaimer,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<MealType>(
                      initialValue: _mealType,
                      decoration: InputDecoration(
                        labelText: l10n.scanSelectMealType,
                        prefixIcon: const Icon(Icons.restaurant_menu_rounded),
                      ),
                      items: MealType.values
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(l10n.mealTypeName(type)),
                            ),
                          )
                          .toList(),
                      onChanged: busy
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() => _mealType = value);
                              }
                            },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _portionController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !busy,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: l10n.scanConfirmPortion,
                        prefixIcon: const Icon(Icons.scale_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _customNameController,
                      enabled: !busy,
                      decoration: InputDecoration(
                        labelText: l10n.scanCustomFoodName,
                        prefixIcon: const Icon(Icons.edit_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notesController,
                      enabled: !busy,
                      maxLines: 2,
                      maxLength: 1000,
                      decoration: InputDecoration(
                        labelText: l10n.scanMealNotes,
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      AppNotice(
                        icon: Icons.error_outline_rounded,
                        message: _error!,
                        color: scheme.error,
                      ),
                    ],
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: busy ? null : _confirm,
                      child: busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(l10n.scanSaveMeal),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutrientTile extends StatelessWidget {
  const _NutrientTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _VitaminChip extends StatelessWidget {
  const _VitaminChip({required this.vitamin});

  final VitaminInfo vitamin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            vitamin.name,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (vitamin.amountLabel.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              vitamin.amountLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (vitamin.dailyValuePercent != null) ...[
            const SizedBox(height: 2),
            Text(
              '${vitamin.dailyValuePercent!.toStringAsFixed(0)}% DV',
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.blue,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.recommendation,
    required this.reason,
  });

  final String recommendation;
  final String reason;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final normalized = recommendation.toUpperCase();
    final Color color;
    final IconData icon;
    final String title;
    switch (normalized) {
      case 'GOOD':
        color = AppColors.emerald;
        icon = Icons.verified_rounded;
        title = l10n.scanRecommendationGood;
      case 'LIMIT':
        color = scheme.error;
        icon = Icons.warning_amber_rounded;
        title = l10n.scanRecommendationLimit;
      default:
        color = AppColors.amber;
        icon = Icons.balance_rounded;
        title = l10n.scanRecommendationModerate;
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBadge(
            icon: icon,
            color: color,
            size: 38,
            iconSize: 19,
            radius: 12,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.scanRecommendationTitle,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (reason.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    reason.trim(),
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
