import 'package:flutter/material.dart';
import 'package:dev_buddy/components/header.dart';
import 'package:dev_buddy/components/ip_display.dart';
import 'package:dev_buddy/components/wireless_debug_toggler.dart';
import 'package:dev_buddy/components/adb_command_snippet.dart';
import 'package:dev_buddy/components/footer.dart';
import 'package:dev_buddy/vehicle_counter/screens/vehicle_counter_home_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _ipAddress;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          // Rebuild the widget to refresh all components
          setState(() {});
        },
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: 60), // Space for navigation bar
              Header(),
              IPDisplay(
                onIPUpdate: (ip) {
                  setState(() {
                    _ipAddress = ip;
                  });
                },
              ),
              WirelessDebugToggler(),
              const SizedBox(height: 16),
              _buildVehicleCounterCard(),
              ADBCommandSnippet(ipAddress: _ipAddress),
              Footer(),
              const SizedBox(height: 20), // Space for bottom navigation
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleCounterCard() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const VehicleCounterHomeScreen()),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.directions_car,
                  color: Colors.blue,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vehicle Counter',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'AI-powered vehicle detection and counting',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}