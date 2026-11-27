import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../models/driver_account_view_data.dart';
import '../utils/driver_account_formatters.dart';
import '../utils/driver_account_strings.dart';
import 'driver_account_section_primitives.dart';

class DriverVehicleCard extends StatelessWidget {
  const DriverVehicleCard({super.key, required this.data});
  final DriverAccountViewData data;

  @override
  Widget build(BuildContext context) => DriverAccountSectionCard(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const DriverAccountSectionHeading(
            icon: Icons.two_wheeler_rounded,
            title: DriverAccountStrings.vehicleTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          DriverAccountDetailRow(
            label: DriverAccountStrings.vehicleName,
            value: data.vehicleBrandModel.isEmpty
                ? DriverAccountStrings.vehicleFallback
                : data.vehicleBrandModel,
          ),
          const DriverAccountDivider(),
          DriverAccountDetailRow(
            label: DriverAccountStrings.vehicleType,
            value: driverVehicleTypeLabel(data.vehicleType),
          ),
          const DriverAccountDivider(),
          DriverAccountDetailRow(
            label: DriverAccountStrings.vehicleColor,
            value: driverAccountValue(data.vehicleColor),
          ),
          const DriverAccountDivider(),
          DriverAccountDetailRow(
            label: DriverAccountStrings.licensePlate,
            value: driverAccountValue(data.licensePlate),
            highlight: true,
          ),
        ],
      ),
    ),
  );
}
