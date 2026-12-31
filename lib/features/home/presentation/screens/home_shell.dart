import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_screen_header.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/entities/driver_trip.dart';
import '../cubit/trips_cubit.dart';
import '../cubit/vehicles_cubit.dart';
import '../widgets/driver_bottom_nav.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'shipment_verification_screen.dart';
import 'trip_details_screen.dart';
import 'trips_screen.dart';
import 'vehicles_screen.dart';

/// The signed-in driver's shell: five tabs over a shared
/// [DriverBottomNav] — الرئيسية، شحناتي، سيارات، رحلاتي، حسابي.
///
/// The [TripsCubit] and [VehiclesCubit] live here so every tab
/// (and the profile stats) reads the same loaded data. Trip
/// details and shipment verification are pushed screens without
/// the nav bar, exactly as in the designs.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, this.initialIndex = 0});

  /// Tab shown first (الرئيسية by default).
  final int initialIndex;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<TripsCubit>()..load()),
        BlocProvider(create: (_) => sl<VehiclesCubit>()..load()),
      ],
      child: _HomeShellView(initialIndex: initialIndex),
    );
  }
}

class _HomeShellView extends StatefulWidget {
  const _HomeShellView({required this.initialIndex});

  final int initialIndex;

  @override
  State<_HomeShellView> createState() => _HomeShellViewState();
}

class _HomeShellViewState extends State<_HomeShellView> {
  late int _index = widget.initialIndex;

  /// The circular action button beside the pill (customer
  /// design): search focuses the trips search, «سيارات» adds
  /// a vehicle, «شحناتي» refreshes, «حسابي» has none.
  final _tripsSearchFocus = FocusNode();
  final _addVehicleSignal = ValueNotifier<int>(0);

  @override
  void dispose() {
    _tripsSearchFocus.dispose();
    _addVehicleSignal.dispose();
    super.dispose();
  }

  void _focusTripsSearch() {
    setState(() => _index = 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tripsSearchFocus.requestFocus();
    });
  }

  void _openTripDetails(DriverTrip trip) {
    final tripsCubit = context.read<TripsCubit>();
    final authCubit = context.read<AuthCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripDetailsScreen(
          tripId: trip.id,
          kind: trip.kind,
          // A keeper handover moves the driver: refresh the
          // trips and his server-recorded current location alike.
          onTripChanged: () async {
            await Future.wait([
              tripsCubit.refresh(),
              authCubit.refreshCurrentUser(),
            ]);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onOpenTripDetails: _openTripDetails),
          const _ShipmentsTab(),
          VehiclesScreen(addSignal: _addVehicleSignal),
          TripsScreen(
            onOpenTripDetails: _openTripDetails,
            searchFocusNode: _tripsSearchFocus,
          ),
          ProfileScreen(onOpenVehicles: () => setState(() => _index = 2)),
        ],
      ),
      bottomNavigationBar: DriverBottomNav(
        currentIndex: _index,
        actionIcon: switch (_index) {
          0 || 3 => Icons.search,
          1 => Icons.refresh,
          2 => Icons.add_rounded,
          _ => null,
        },
        actionTooltip: switch (_index) {
          0 || 3 => 'بحث في الرحلات',
          1 => 'تحديث',
          2 => 'إضافة مركبة',
          _ => null,
        },
        onAction: switch (_index) {
          0 || 3 => _focusTripsSearch,
          1 => () => context.read<TripsCubit>().refresh(),
          2 => () => _addVehicleSignal.value++,
          _ => null,
        },
        onTap: (i) {
          setState(() => _index = i);
          // «حسابي»: re-read the user so «الموقع الحالي» follows
          // the latest keeper OTP handover (IndexedStack keeps the
          // profile state alive between tab visits).
          if (i == 4) context.read<AuthCubit>().refreshCurrentUser();
        },
      ),
    );
  }
}

/// «شحناتي» tab — the shipment-verification checklist for the next
/// scheduled trip, inside the shell (bottom nav stays visible).
/// Verifying all shipments here departs the trip, exactly like
/// the flow pushed from the trip details.
class _ShipmentsTab extends StatelessWidget {
  const _ShipmentsTab();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppScreenHeader(
        title: 'التحقق من الشحنات',
        showBack: false,
      ),
      body: BlocBuilder<TripsCubit, TripsState>(
        builder: (context, state) {
          return switch (state) {
            TripsLoading() => const Center(child: CircularProgressIndicator()),
            TripsError(:final message) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(message, textAlign: TextAlign.center),
              ),
            ),
            TripsLoaded() => _verificationFor(context, state),
          };
        },
      ),
    );
  }

  Widget _verificationFor(BuildContext context, TripsLoaded state) {
    // The check applies at BOTH ends (Ahmed, 2026-12-29): source
    // before the source keeper departs, destination before the
    // destination keeper receives — intercity and transfer alike.
    // An unchecked trip comes first, destination before source.
    final active = state.trips.where((trip) => trip.checkStage != null).toList()
      ..sort((a, b) {
        final aChecked = a.driverCheckedAt(a.checkStage!) ? 1 : 0;
        final bChecked = b.driverCheckedAt(b.checkStage!) ? 1 : 0;
        if (aChecked != bChecked) return aChecked.compareTo(bChecked);
        final aRank = a.isInProgress ? 0 : 1;
        final bRank = b.isInProgress ? 0 : 1;
        return aRank.compareTo(bRank);
      });
    if (active.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'لا توجد رحلة بانتظار التحقق من شحناتها',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final trip = active.first;
    return ShipmentVerificationBody(
      key: ValueKey(
        'verify-tab-${trip.kind.name}-${trip.id}-${trip.status.value}',
      ),
      tripId: trip.id,
      kind: trip.kind,
      tripNumber: trip.tripNumber,
      onChecked: () {
        context.read<TripsCubit>().refresh();
        context.read<AuthCubit>().refreshCurrentUser();
      },
    );
  }
}
