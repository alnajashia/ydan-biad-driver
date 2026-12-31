import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_enums.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/vehicle.dart';
import '../cubit/vehicles_cubit.dart';
import '../widgets/home_chrome.dart';

/// «إضافة مركبة» / «تعديل المركبة» (Ahmed, 2026-12-29).
///
/// Adding: type (catalog), model, year (optional), plate number,
/// الحمولة القصوى and تعمل/لا تعمل. Editing: plate number, type,
/// model and year are shown read-only — the driver may change
/// ONLY الحمولة القصوى and تعمل/لا تعمل, and only those two are
/// ever sent to PATCH /driver/vehicles/{id}.
class VehicleFormScreen extends StatefulWidget {
  const VehicleFormScreen.add({super.key, required this.cubit})
    : vehicle = null;

  const VehicleFormScreen.edit({
    super.key,
    required this.cubit,
    required Vehicle this.vehicle,
  });

  final VehiclesCubit cubit;

  /// Null when adding a new vehicle.
  final Vehicle? vehicle;

  bool get isEdit => vehicle != null;

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _modelCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _capacityCtrl = TextEditingController();

  List<VehicleTypeOption> _types = VehicleTypeOption.fallback;
  String? _typeCode;
  late VehicleStatus _status;
  bool _saving = false;
  Failure? _failure;

  Vehicle? get _vehicle => widget.vehicle;

  @override
  void initState() {
    super.initState();
    final vehicle = _vehicle;
    _status = vehicle?.status ?? VehicleStatus.active;
    if (vehicle != null) {
      final load = vehicle.maxLoadKg;
      _capacityCtrl.text = load == null
          ? ''
          : Formatters.weightKg(load).replaceAll(' كجم', '');
    } else {
      _typeCode = _types.first.code;
      widget.cubit.vehicleTypes().then((types) {
        if (!mounted || types.isEmpty) return;
        setState(() {
          _types = types;
          if (!types.any((t) => t.code == _typeCode)) {
            _typeCode = types.first.code;
          }
        });
      });
    }
    for (final ctrl in [_modelCtrl, _yearCtrl, _plateCtrl, _capacityCtrl]) {
      ctrl.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final ctrl in [_modelCtrl, _yearCtrl, _plateCtrl, _capacityCtrl]) {
      ctrl.removeListener(_onChanged);
      ctrl.dispose();
    }
    super.dispose();
  }

  double? get _capacity => Formatters.positiveWeight(_capacityCtrl.text.trim());

  int? get _year => int.tryParse(_yearCtrl.text.trim());

  bool get _yearValid {
    if (_yearCtrl.text.trim().isEmpty) return true;
    final year = _year;
    return year != null && year >= 1950 && year <= DateTime.now().year + 1;
  }

  /// Save stays grey until the form can really be sent: adding
  /// needs every required field; editing needs an actual change
  /// to الحمولة القصوى or تعمل/لا تعمل.
  bool get _canSave {
    if (_saving || _capacity == null) return false;
    final vehicle = _vehicle;
    if (vehicle == null) {
      return _typeCode != null &&
          _modelCtrl.text.trim().isNotEmpty &&
          _plateCtrl.text.trim().isNotEmpty &&
          _yearValid;
    }
    return _capacity != vehicle.maxLoadKg || _status != vehicle.status;
  }

  String? _serverError(String field) => _failure?.firstErrorFor(field);

  Future<void> _save() async {
    if (!_canSave) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final vehicle = _vehicle;
    final failure = vehicle == null
        ? await widget.cubit.addVehicle(
            typeCode: _typeCode!,
            model: _modelCtrl.text.trim(),
            year: _yearCtrl.text.trim().isEmpty ? null : _year,
            plateNumber: _plateCtrl.text.trim(),
            status: _status,
            maxLoadKg: _capacity!,
          )
        : await widget.cubit.updateVehicle(
            vehicle.id,
            maxLoadKg: _capacity,
            status: _status,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _failure = failure);
    // Re-run validators so the server's field errors render
    // under their fields; a general failure shows as a banner.
    _formKey.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = _vehicle;
    return Scaffold(
      appBar: AppScreenHeader(
        title: vehicle == null ? 'إضافة مركبة' : 'تعديل المركبة',
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            children: [
              if (_failure != null && _failure!.fieldErrors.isEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.errorTint(Theme.of(context).brightness),
                    borderRadius: AppRadius.borderMd,
                    border: Border.all(color: AppColors.error),
                  ),
                  child: Text(
                    _failure!.message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (vehicle == null) ..._addFields() else ..._editFields(vehicle),
              const SizedBox(height: AppSpacing.lg),
              _StatusPicker(
                value: _status,
                enabled: !_saving,
                onChanged: (status) => setState(() => _status = status),
              ),
              if (_serverError('status') != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _FieldError(_serverError('status')!),
              ],
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: vehicle == null ? 'إضافة المركبة' : 'حفظ التعديلات',
                icon: vehicle == null ? Icons.add : Icons.check,
                isLoading: _saving,
                onPressed: _canSave ? _save : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _addFields() {
    return [
      Text('نوع المركبة', style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: AppSpacing.sm),
      DropdownButtonFormField<String>(
        initialValue: _typeCode,
        isExpanded: true,
        items: [
          for (final type in _types)
            DropdownMenuItem(value: type.code, child: Text(type.label)),
        ],
        onChanged: _saving ? null : (code) => setState(() => _typeCode = code),
        validator: (_) =>
            _serverError('type') ??
            (_typeCode == null ? 'اختر نوع المركبة' : null),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        label: 'الموديل',
        controller: _modelCtrl,
        hint: 'مثال: Toyota Hilux',
        maxLength: 255,
        enabled: !_saving,
        validator: (v) =>
            _serverError('model') ??
            ((v ?? '').trim().isEmpty ? 'أدخل الموديل' : null),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        label: 'سنة الصنع (اختياري)',
        controller: _yearCtrl,
        hint: 'مثال: 2021',
        keyboardType: TextInputType.number,
        maxLength: 4,
        enabled: !_saving,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: (_) =>
            _serverError('year') ?? (_yearValid ? null : 'أدخل سنة صنع صحيحة'),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppTextField(
        label: 'رقم المركبة',
        controller: _plateCtrl,
        maxLength: 50,
        enabled: !_saving,
        validator: (v) =>
            _serverError('plate_number') ??
            ((v ?? '').trim().isEmpty ? 'أدخل رقم المركبة' : null),
      ),
      const SizedBox(height: AppSpacing.lg),
      _capacityField(),
    ];
  }

  List<Widget> _editFields(Vehicle vehicle) {
    // Read-only identity: shown, never editable, never sent.
    return [
      HomeCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _ReadOnlyRow(label: 'رقم المركبة', value: vehicle.plateNumber),
            const Divider(height: 1),
            _ReadOnlyRow(
              label: 'نوع المركبة',
              value: vehicle.displayTypeLabel ?? 'غير محدد',
            ),
            const Divider(height: 1),
            _ReadOnlyRow(label: 'الموديل', value: vehicle.name),
            const Divider(height: 1),
            _ReadOnlyRow(
              label: 'سنة الصنع',
              value: vehicle.year?.toString() ?? 'غير محددة',
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      _capacityField(),
    ];
  }

  Widget _capacityField() {
    return AppTextField(
      label: 'الحمولة القصوى (كجم)',
      controller: _capacityCtrl,
      hint: 'مثال: 1200',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      enabled: !_saving,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      validator: (_) =>
          _serverError('max_load_kg') ??
          (_capacity == null ? 'أدخل حمولة قصوى أكبر من صفر' : null),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.start,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            Icons.lock_outline,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

/// تعمل / لا تعمل — the vehicle's only two states.
class _StatusPicker extends StatelessWidget {
  const _StatusPicker({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final VehicleStatus value;
  final bool enabled;
  final ValueChanged<VehicleStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('الحالة', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<VehicleStatus>(
          segments: const [
            ButtonSegment(
              value: VehicleStatus.active,
              label: Text('تعمل'),
              icon: Icon(Icons.check_circle_outline),
            ),
            ButtonSegment(
              value: VehicleStatus.inactive,
              label: Text('لا تعمل'),
              icon: Icon(Icons.build_outlined),
            ),
          ],
          selected: {value},
          onSelectionChanged: enabled
              ? (selected) => onChanged(selected.first)
              : null,
          showSelectedIcon: false,
        ),
      ],
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.error),
    );
  }
}
