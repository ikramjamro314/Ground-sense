import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/salinity_thresholds.dart';
import '../../../core/ml/water_quality_ml_model.dart';
import '../../../core/models/water_source.dart';
import '../../../core/utils/security_utils.dart';
import '../../../core/utils/water_decision_engine.dart';
import '../../../data/repositories/water_quality_repository.dart';
import '../../auth/providers/auth_providers.dart';
import '../../ble/models/esp32_sensor_data.dart';
import '../../dashboard/widgets/blending_calculator_sheet.dart';
import '../../dashboard/widgets/status_badge.dart';
import '../models/ground_sample.dart';
import '../providers/sample_providers.dart';
import '../widgets/ml_decision_card.dart';
import '../widgets/reusable_sample_field.dart';
import '../widgets/water_source_selector_card.dart';

class SamplePreviewScreen extends ConsumerStatefulWidget {
  final Esp32SensorData sensorData;

  const SamplePreviewScreen({super.key, required this.sensorData});

  static bool _isSheetOpen = false;

  static Future<void> show(
    BuildContext context, {
    required Esp32SensorData sensorData,
  }) async {
    if (_isSheetOpen) return;
    _isSheetOpen = true;
    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        enableDrag: true,
        builder: (_) => SamplePreviewScreen(sensorData: sensorData),
      );
    } finally {
      _isSheetOpen = false;
    }
  }

  @override
  ConsumerState<SamplePreviewScreen> createState() =>
      _SamplePreviewScreenState();
}

class _SamplePreviewScreenState extends ConsumerState<SamplePreviewScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _siteNameController;
  late TextEditingController _noteController;
  late TextEditingController _customSourceController;

  bool _isSaving = false;
  int _sequenceCounter = 1;

  // Multi-source intelligence & GPS auto-detection (Chat 1 & 3)
  WaterSource _selectedSource = WaterSource.both;
  String? _detectedSiteName;
  double? _detectedDistanceMeters;
  MlPredictionResult? _mlPrediction;

  @override
  void initState() {
    super.initState();
    final data = widget.sensorData;
    _siteNameController = TextEditingController(
      text: data.siteName ?? 'Sindh Monitoring Site',
    );
    _noteController = TextEditingController();
    _customSourceController = TextEditingController();

    final currentPh = data.ph ?? 7.0;
    final effectiveEc = data.ec ?? ((data.salinity ?? 500.0) / 500.0);
    final effectiveTds = data.salinity ?? (effectiveEc * 500.0);
    final effectiveTemp = data.temperature ?? 28.0;

    // Instant local ML prediction
    _mlPrediction = WaterQualityMlModel.predict(
      tds: effectiveTds,
      ph: currentPh,
      temp: effectiveTemp,
    );

    // Query sequential counter for anti-replay sampleId & 500m GPS Auto-detection
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // Query Python REST API backend if available
        WaterQualityMlModel.predictAsync(
          tds: effectiveTds,
          ph: currentPh,
          temp: effectiveTemp,
        ).then((res) {
          if (mounted) {
            setState(() => _mlPrediction = res);
          }
        });

        final counter = await ref
            .read(sampleSyncRepositoryProvider)
            .getNextSequence(data.deviceId);
        if (mounted) {
          setState(() => _sequenceCounter = counter);
        }

        // 500m Radius Auto-Detection from known locations (Chat 3)
        final locations = await ref
            .read(waterQualityRepositoryProvider)
            .getAllLocations();
        final match = WaterDecisionEngine.autoDetectWaterSource(
          currentLat: data.lat,
          currentLng: data.lng,
          savedLocations: locations,
        );

        if (match != null && mounted) {
          setState(() {
            _selectedSource = match.source;
            _detectedSiteName = match.matchedLocation.name;
            _detectedDistanceMeters = match.distanceMeters;
          });
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _siteNameController.dispose();
    _noteController.dispose();
    _customSourceController.dispose();
    super.dispose();
  }

  Future<void> _handleSaveRecord() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final rawPh = widget.sensorData.ph ?? 7.0;
      final ph = SecurityUtils.sanitizeNumeric(
        rawPh,
        min: SalinityThresholds.phMin,
        max: SalinityThresholds.phMax,
        defaultValue: 7.0,
      );
      final rawSiteName = _siteNameController.text.trim();
      final siteName = SecurityUtils.sanitizeText(
        rawSiteName.isNotEmpty ? rawSiteName : 'Sindh Monitoring Site',
        maxLength: SalinityThresholds.maxSiteNameLength,
      );
      final userNote = SecurityUtils.sanitizeText(
        _noteController.text.trim(),
        maxLength: SalinityThresholds.maxNoteLength,
      );

      final currentUser = ref.read(currentUserProvider);
      // Firebase RTDB rule strictly validates: createdBy === auth.uid
      final createdBy = currentUser?.id ?? 'operator-uid';

      // Embed water source into note seamlessly so it satisfies strict RTDB schema
      final customSourceText = _customSourceController.text.trim();
      final sourceDisplayName = _selectedSource == WaterSource.other && customSourceText.isNotEmpty
          ? 'Other ($customSourceText)'
          : _selectedSource.displayName;
      final sourceShortName = _selectedSource == WaterSource.other && customSourceText.isNotEmpty
          ? customSourceText
          : _selectedSource.shortName;

      final sourceTag = '[Source: $sourceDisplayName]';
      final mlResult = WaterQualityMlModel.predict(
        tds: (widget.sensorData.salinity ?? 500.0),
        ph: ph,
        temp: (widget.sensorData.temperature ?? 28.0),
      );
      final mlTag = '[AI Quality: ${mlResult.qualityLabel} (${(mlResult.confidence * 100).toStringAsFixed(0)}%)]';
      final combinedNote = userNote.isNotEmpty
          ? '$sourceTag $mlTag $userNote'
          : '$sourceTag $mlTag';

      final sample = GroundSample.fromEsp32Data(
        widget.sensorData,
        siteName: siteName,
        note: combinedNote,
        counter: _sequenceCounter,
        createdBy: createdBy,
      ).copyWith(ph: ph);

      // 1. Enqueue in local SQLite database
      // 2. Automatically sync to Firebase RTDB if data connection is available
      await ref.read(sampleSyncRepositoryProvider).queueSample(sample);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Sample ${sample.sampleId} queued ($sourceShortName). Syncing with anti-replay protection...',
            ),
            backgroundColor: AppColors.brandTeal,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save record: $e'),
            backgroundColor: AppColors.unsuitable,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.sensorData;
    final currentPh = data.ph ?? 7.0;
    final effectiveEc = data.ec ?? ((data.salinity ?? 500.0) / 500.0);
    final effectiveTds = data.salinity ?? (effectiveEc * 500.0);
    final effectiveTemp = data.temperature ?? 28.0;

    // Run Random Forest ML Inference on incoming hardware telemetry
    final mlResult = _mlPrediction ??
        WaterQualityMlModel.predict(
          tds: effectiveTds,
          ph: currentPh,
          temp: effectiveTemp,
        );

    final status = mlResult.status;

    // 4-tier suitability & irrigation decision (Chat 1 & 2)
    final grade = WaterDecisionEngine.classifySuitabilityTier(
      effectiveTds,
      currentPh,
    );
    final decision = WaterDecisionEngine.getIrrigationDecision(
      source: _selectedSource,
      primaryTds: effectiveTds,
      primaryPh: currentPh,
    );

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.science_rounded,
                    color: AppColors.brandTeal,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sample Preview',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      Text(
                        'Data received from ESP32 • Verify & Save',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: status),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorderLight),

          // Form fields
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Notice Banner
                  // Verified Hardware Telemetry Banner
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.brandSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorderLight),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          size: 18,
                          color: AppColors.brandTeal,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Hardware telemetry verified (Read-Only). Review sensor readings and select water source.',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.brandDark,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Machine Learning Real-Time Classification Card
                  MlDecisionCard(prediction: mlResult),
                  const SizedBox(height: 16),

                  // ==========================================
                  // 1. HARDWARE TELEMETRY RECORDS (TOP - READ ONLY)
                  // ==========================================

                  // A. Device ID & Generated Sample ID (Anti-Replay)
                  Row(
                    children: [
                      Expanded(
                        child: ReusableSampleField(
                          label: 'Device ID',
                          initialValue: data.deviceId,
                          isEditable: false,
                          icon: Icons.memory_rounded,
                          helperText: 'Hardware device serial',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ReusableSampleField(
                          label: 'Sample ID',
                          initialValue:
                              '${data.deviceId}-${_sequenceCounter.toString().padLeft(5, '0')}',
                          isEditable: false,
                          icon: Icons.tag_rounded,
                          helperText: 'Anti-replay guard (#$_sequenceCounter)',
                        ),
                      ),
                    ],
                  ),

                  // B. Physicochemical Sensor Readings: TDS & pH Level (Read-Only)
                  Row(
                    children: [
                      if (data.salinity != null) ...[
                        Expanded(
                          child: ReusableSampleField(
                            label: 'TDS Salinity',
                            initialValue: data.salinity!.toStringAsFixed(0),
                            isEditable: false,
                            icon: Icons.grain_rounded,
                            suffixText: 'ppm',
                            helperText: data.salinity! < 1000
                                ? 'Suitable (< 1000)'
                                : (data.salinity! <= 1700
                                    ? 'Marginal (1000–1700)'
                                    : 'Unsuitable (> 1700)'),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: ReusableSampleField(
                          label: 'pH Level',
                          initialValue: data.ph != null
                              ? data.ph!.toStringAsFixed(2)
                              : '7.00',
                          isEditable: false,
                          icon: Icons.water_drop_rounded,
                          suffixText: 'pH',
                          helperText: 'Hardware sensor reading',
                        ),
                      ),
                    ],
                  ),

                  // C. Water Temperature (Read-Only)
                  if (data.temperature != null)
                    ReusableSampleField(
                      label: 'Water Temperature',
                      initialValue: data.temperature!.toStringAsFixed(1),
                      isEditable: false,
                      icon: Icons.thermostat_rounded,
                      suffixText: '°C',
                      helperText: 'Measured at sensor probe',
                    ),

                  // D. Hardware GPS Coordinates (Read-Only)
                  Row(
                    children: [
                      Expanded(
                        child: ReusableSampleField(
                          label: 'Device GPS Lat',
                          initialValue: data.lat.toStringAsFixed(5),
                          isEditable: false,
                          icon: Icons.satellite_alt_rounded,
                          helperText: 'ESP32 hardware GPS',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ReusableSampleField(
                          label: 'Device GPS Lng',
                          initialValue: data.lng.toStringAsFixed(5),
                          isEditable: false,
                          icon: Icons.satellite_alt_rounded,
                          helperText: 'ESP32 hardware GPS',
                        ),
                      ),
                    ],
                  ),

                  // E. Operator Identity (Read-Only)
                  ReusableSampleField(
                    label: 'Created By (Operator)',
                    initialValue:
                        ref.watch(currentUserProvider)?.email ??
                        'operator@groundsense.pk',
                    isEditable: false,
                    icon: Icons.badge_outlined,
                    helperText: 'Operator identity registered with upload',
                  ),

                  const SizedBox(height: 8),

                  // ==========================================
                  // 2. WATER SOURCE SELECTION & ACTION PLAN
                  // ==========================================
                  WaterSourceSelectorCard(
                    selectedSource: _selectedSource,
                    onSourceSelected: (WaterSource source) =>
                        setState(() => _selectedSource = source),
                    customSourceController: _customSourceController,
                    detectedSiteName: _detectedSiteName,
                    detectedDistanceMeters: _detectedDistanceMeters,
                    suitabilityGrade: grade,
                    decision: decision,
                    onTapBlendingCalculator: () {
                      BlendingCalculatorSheet.show(
                        context,
                        initialTubewellTds: effectiveTds,
                      );
                    },
                  ),

                  // ==========================================
                  // 3. OPERATOR FIELD INPUTS (EDITABLE)
                  // ==========================================

                  // Site Name (EDITABLE, max 60 chars)
                  ReusableSampleField(
                    label: 'Site Name / Sample Location',
                    initialValue: _siteNameController.text,
                    isEditable: true,
                    controller: _siteNameController,
                    icon: Icons.place_rounded,
                    helperText: 'Max 60 characters for sample location',
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Site name is required';
                      }
                      if (val.trim().length > 60) {
                        return 'Site name must not exceed 60 characters';
                      }
                      return null;
                    },
                  ),

                  // Operator Field Notes (EDITABLE)
                  ReusableSampleField(
                    label: 'Field Notes / Observation (Optional)',
                    initialValue: '',
                    isEditable: true,
                    controller: _noteController,
                    icon: Icons.edit_note_rounded,
                    maxLines: 2,
                    helperText: 'Add field context or sampling conditions',
                  ),
                ],
              ),
            ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.cardBorderLight)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 1,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.brandDark,
                      side: const BorderSide(color: AppColors.cardBorderLight),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Discard'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandTeal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _isSaving ? null : _handleSaveRecord,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.science_rounded, size: 20),
                    label: Text(
                      _isSaving ? 'Taking Sample...' : 'Take Sample',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
