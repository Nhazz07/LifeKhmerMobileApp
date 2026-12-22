import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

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
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.document_scanner_outlined,
                            size: 64,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.scanChooseImage,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.scanSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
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
                  ] else ...[
                    AppCard(
                      padding: const EdgeInsets.all(10),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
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
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_analyzing)
                        AppCard(
                          child: Column(
                            children: [
                              const CircularProgressIndicator(),
                              const SizedBox(height: 12),
                              Text(
                                l10n.scanAnalyzing,
                                textAlign: TextAlign.center,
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
                    ],
                  ],
                  if (result != null) ...[
                    const SizedBox(height: 16),
                    AppCard(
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
                              Chip(
                                label: Text(
                                  '${(result.confidence * 100).clamp(0, 100).toStringAsFixed(0)}%',
                                ),
                                avatar: const Icon(
                                  Icons.verified_outlined,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            result.detectedFoodName,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${l10n.scanConfidence}: ${(result.confidence * 100).clamp(0, 100).toStringAsFixed(0)}%',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Divider(height: 26),
                          Text(
                            l10n.scanEstimatedNutrition,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _EstimateRow(
                            label: l10n.nutritionCalories,
                            value:
                                '${(result.estimatedCalories * scale).toStringAsFixed(0)} ${l10n.commonKcal}',
                          ),
                          _EstimateRow(
                            label: l10n.dashProtein,
                            value:
                                '${(result.estimatedProtein * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                          ),
                          _EstimateRow(
                            label: l10n.dashCarbs,
                            value:
                                '${(result.estimatedCarbohydrates * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                          ),
                          _EstimateRow(
                            label: l10n.nutritionSugar,
                            value:
                                '${(result.estimatedSugar * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                          ),
                          _EstimateRow(
                            label: l10n.dashFat,
                            value:
                                '${(result.estimatedFat * scale).toStringAsFixed(1)} ${l10n.commonGrams}',
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.scanDisclaimer,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontStyle: FontStyle.italic,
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
                        prefixIcon: const Icon(Icons.schedule_rounded),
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
                      Text(
                        _error!,
                        style: TextStyle(color: theme.colorScheme.error),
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
                  if (_imageBytes != null &&
                      result == null &&
                      _error != null) ...[
                    const SizedBox(height: 8),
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

class _EstimateRow extends StatelessWidget {
  const _EstimateRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
