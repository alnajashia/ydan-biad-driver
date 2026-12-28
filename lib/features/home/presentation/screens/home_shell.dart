import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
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

  void _openTripDetails(DriverTrip trip) {
    final tripsCubit = context.read<TripsCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripDetailsScreen(
          tripId: trip.id,
          kind: trip.kind,
          onTripChanged: tripsCubit.refresh,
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
          const VehiclesScreen(),
          TripsScreen(onOpenTripDetails: _openTripDetails),
          ProfileScreen(onOpenVehicles: () => setState(() => _index = 2)),
        ],
      ),
      bottomNavigationBar: DriverBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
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
      appBar: AppBar(
        title: const Text('التحقق من الشحنات'),
        automaticallyImplyLeading: false,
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
    // Verification/depart is the intercity flow; a scheduled
    // transfer trip starts with the source keeper's handover.
    final scheduled = state.trips
        .where((trip) => trip.isScheduled && !trip.isTransfer)
        .toList();
    if (scheduled.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'لا توجد رحلة مجدولة بانتظار التحقق من شحناتها',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final trip = scheduled.first;
    return ShipmentVerificationBody(
      key: ValueKey('verify-tab-${trip.kind.name}-${trip.id}'),
      tripId: trip.id,
      kind: trip.kind,
      tripNumber: trip.tripNumber,
      onDeparted: (_) => context.read<TripsCubit>().refresh(),
    );
  }
}
