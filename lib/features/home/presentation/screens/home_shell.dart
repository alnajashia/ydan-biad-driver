import 'package:flutter/material.dart';

import '../widgets/driver_bottom_nav.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'shipment_verification_screen.dart';
import 'trip_details_screen.dart';
import 'trips_screen.dart';
import 'vehicles_screen.dart';

/// The driver app's home shell: five tabs over a shared
/// [DriverBottomNav] — الرئيسية، شحناتي، سيارات، رحلاتي، حسابي.
///
/// Trip details and the shipment verification are also reachable as
/// pushed screens (without the nav bar), exactly as in the designs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialIndex = 0});

  /// Tab shown first (الرئيسية by default).
  final int initialIndex;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index = widget.initialIndex;

  void _openTripDetails() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TripDetailsScreen()),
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
          ProfileScreen(
            onOpenVehicles: () => setState(() => _index = 2),
          ),
        ],
      ),
      bottomNavigationBar: DriverBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

/// «شحناتي» tab — the shipment-verification content inside the
/// shell (bottom nav stays visible); completing it resets the
/// checks so the list can be verified again.
class _ShipmentsTab extends StatelessWidget {
  const _ShipmentsTab();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التحقق من الشحنات'),
        automaticallyImplyLeading: false,
      ),
      body: ShipmentVerificationBody(onCompleted: () {}),
    );
  }
}
