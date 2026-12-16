import 'package:flutter/material.dart';
import '../../../../driver/screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/utils/identity_validation.dart';
import '../driver_auth_strings.dart';
import '../widgets/driver_auth_field.dart';
import 'driver_register_data.dart';
import 'driver_register_validation.dart';

class DriverVehicleStep extends StatelessWidget {
  const DriverVehicleStep({super.key, required this.data, this.issue});
  final DriverRegisterData data;
  final DriverRegisterIssue? issue;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        DriverAuthStrings.vehicleType,
        style: AppTextStyles.labelLarge.copyWith(
          color: DriverColors.textPrimary,
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      _VehicleTypes(data: data),
      const SizedBox(height: AppSpacing.lg),
      DriverAuthField(
        label: DriverAuthStrings.vehicleModel,
        icon: Icons.commute_rounded,
        hint: DriverAuthStrings.vehicleModelHint,
        initialValue: data.vehicleBrandModel,
        error: issue?.forField(DriverRegisterField.model),
        onChanged: (v) => data.vehicleBrandModel = v,
      ),
      const SizedBox(height: AppSpacing.lg),
      DriverAuthField(
        label: DriverAuthStrings.vehicleColor,
        icon: Icons.palette_outlined,
        hint: DriverAuthStrings.vehicleColorHint,
        initialValue: data.vehicleColor,
        error: issue?.forField(DriverRegisterField.color),
        onChanged: (v) => data.vehicleColor = v,
      ),
      const SizedBox(height: AppSpacing.lg),
      DriverAuthField(
        label: DriverAuthStrings.licensePlate,
        icon: Icons.pin_outlined,
        hint: DriverAuthStrings.licensePlateHint,
        initialValue: data.licensePlate,
        textCapitalization: TextCapitalization.characters,
        inputFormatters: IdentityValidation.licensePlateFormatters,
        textInputAction: TextInputAction.done,
        error: issue?.forField(DriverRegisterField.plate),
        onChanged: (v) => data.licensePlate = v,
      ),
    ],
  );
}

class _VehicleTypes extends StatefulWidget {
  const _VehicleTypes({required this.data});

  final DriverRegisterData data;

  @override
  State<_VehicleTypes> createState() => _VehicleTypesState();
}

class _VehicleTypesState extends State<_VehicleTypes> {
  static const _icons = [
    Icons.two_wheeler_rounded,
    Icons.directions_car_rounded,
    Icons.local_shipping_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final vertical = MediaQuery.textScalerOf(context).scale(14) > 18;
    const types = DriverRegisterData.vehicleTypes;
    return Flex(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      crossAxisAlignment: vertical
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.center,
      spacing: AppSpacing.sm,
      children: [
        for (final (index, type) in types.indexed)
          if (vertical)
            _choice(index, type, true)
          else
            Expanded(child: _choice(index, type, false)),
      ],
    );
  }

  Widget _choice(int index, String type, bool vertical) {
    final selected = type == widget.data.vehicleType;
    final color = selected
        ? DriverColors.accentInk
        : DriverColors.textSecondary;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: () => setState(() => widget.data.vehicleType = type),
        style: OutlinedButton.styleFrom(
          backgroundColor: selected
              ? SoftMinimalismColors.accentTint
              : DriverColors.bgLight,
          foregroundColor: color,
          side: BorderSide(
            color: selected
                ? DriverColors.accent
                : SoftMinimalismColors.outline,
            width: selected ? 2 : 1,
          ),
          shape: const RoundedRectangleBorder(borderRadius: DriverRadius.md),
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.md,
            horizontal: AppSpacing.xs,
          ),
          textStyle: AppTextStyles.labelMedium,
        ),
        child: Flex(
          direction: vertical ? Axis.horizontal : Axis.vertical,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            Icon(_icons[index], size: 24),
            Text(type, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
