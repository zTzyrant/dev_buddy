import 'package:flutter/material.dart';
import 'package:dev_buddy/components/header.dart';
import 'package:dev_buddy/components/ip_display.dart';
import 'package:dev_buddy/components/wireless_debug_toggler.dart';
import 'package:dev_buddy/components/adb_command_snippet.dart';
import 'package:dev_buddy/components/footer.dart';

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
              ADBCommandSnippet(ipAddress: _ipAddress),
              Footer(),
              const SizedBox(height: 20), // Space for bottom navigation
            ],
          ),
        ),
      ),
    );
  }
}