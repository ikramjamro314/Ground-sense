import 'package:flutter/material.dart';

import '../../dashboard/screens/dashboard_screen.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DashboardScreen(initialTab: 1);
  }
}
