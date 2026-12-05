import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/admin_strings.dart';
import '../../widgets/admin_surface.dart';
import 'models/admin_driver_approval_section.dart';
import 'profile_changes/data/admin_driver_media_resolver.dart';
import 'profile_changes/data/admin_driver_profile_change_repository.dart';
import 'profile_changes/widgets/admin_driver_profile_change_queue.dart';
import 'widgets/admin_driver_approval_details.dart';
import 'widgets/admin_driver_approval_selector.dart';
import 'widgets/admin_driver_kyc_sheet.dart';
import 'widgets/admin_driver_registry_panel.dart';

class AdminDriversScreen extends StatefulWidget {
  const AdminDriversScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<AdminDriversScreen> createState() => _AdminDriversScreenState();
}

class _AdminDriversScreenState extends State<AdminDriversScreen> {
  final _supabase = Supabase.instance.client;
  final _profileChangeRepository = SupabaseAdminDriverProfileChangeRepository();
  final _mediaResolver = SupabaseAdminDriverMediaResolver();
  final _search = TextEditingController();

  late AdminDriverApprovalSection _selected;
  late final RealtimeChannel _driversChannel;
  List<DriverModel> _drivers = const [];
  bool _loading = false;
  String? _error;
  int _generation = 0;
  int _pendingChangeCount = 0;
  int _profileRefresh = 0;

  bool get _showProfileChanges =>
      _selected == AdminDriverApprovalSection.profileChanges;

  @override
  void initState() {
    super.initState();
    _selected = AdminDriverApprovalSection.fromIndex(widget.initialTab);
    _fetchDrivers();
    _driversChannel = _supabase
        .channel('admin_drivers_watch')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'drivers',
          callback: (_) => _fetchDrivers(),
        )
        .subscribe();
  }

  @override
  void didUpdateWidget(covariant AdminDriversScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      _selectSection(AdminDriverApprovalSection.fromIndex(widget.initialTab));
    }
  }

  @override
  void dispose() {
    _supabase.removeChannel(_driversChannel);
    _search.dispose();
    super.dispose();
  }

  void _selectSection(AdminDriverApprovalSection section) {
    if (_selected == section) return;
    setState(() {
      _selected = section;
      if (_showProfileChanges) {
        _generation++;
        _loading = false;
      }
    });
    _fetchDrivers();
  }

  void _refresh() {
    if (_showProfileChanges) {
      setState(() => _profileRefresh++);
    } else {
      _fetchDrivers();
    }
  }

  Future<void> _fetchDrivers() async {
    final status = _selected.driverStatus;
    if (!mounted || status == null) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _supabase.rpc(
        'admin_list_drivers',
        params: {'p_status': status},
      );
      if (!mounted || generation != _generation) return;
      final drivers = (response as List<dynamic>)
          .map((item) => DriverModel.fromJson(item as Map<String, dynamic>))
          .toList();
      setState(() => _drivers = drivers);
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = AdminStrings.driverListError);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _openKyc(DriverModel driver) {
    showAdminDriverKycSheet(
      context: context,
      driver: driver,
      onChanged: _fetchDrivers,
      mediaResolver: _mediaResolver,
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    return AdminHudPage(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 620;
          final short = constraints.maxHeight < 550;
          final padding = narrow ? AppSpacing.md : AppSpacing.xl;
          final refresh = _showProfileChanges || !_loading ? _refresh : null;

          return Padding(
            padding: EdgeInsets.fromLTRB(padding, padding, padding, padding),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AdminHeading(
                        title: AdminStrings.driversTitle,
                        subtitle: short ? null : AdminStrings.driversHint,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    if (narrow)
                      IconButton.outlined(
                        tooltip: AdminStrings.refresh,
                        onPressed: refresh,
                        icon: const Icon(Icons.refresh_rounded),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: refresh,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(AdminStrings.refresh),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AdminDriverApprovalSelector(
                  selected: _selected,
                  onSelected: _selectSection,
                  pendingChanges: _pendingChangeCount,
                  workspaceHeight: constraints.maxHeight,
                ),
                const SizedBox(height: AppSpacing.md),
                Expanded(
                  child: AdminDriverApprovalDetails(
                    section: _selected,
                    search: _search,
                    onSearchChanged: (_) => setState(() {}),
                    child: IndexedStack(
                      index: _showProfileChanges ? 1 : 0,
                      sizing: StackFit.expand,
                      children: [
                        AdminDriverRegistryPanel(
                          drivers: _drivers.where((driver) {
                            return [
                              driver.fullName,
                              driver.email,
                              driver.licensePlate,
                            ].whereType<String>().any(
                              (value) => value.toLowerCase().contains(query),
                            );
                          }).toList(),
                          loading: _loading,
                          error: _error,
                          onRetry: _fetchDrivers,
                          onOpenDriver: _openKyc,
                        ),
                        AdminDriverProfileChangeQueue(
                          repository: _profileChangeRepository,
                          mediaResolver: _mediaResolver,
                          refreshRevision: _profileRefresh,
                          onPendingCountChanged: (count) {
                            if (count != _pendingChangeCount) {
                              setState(() => _pendingChangeCount = count);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
