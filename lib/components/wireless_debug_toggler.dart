import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class WirelessDebugToggler extends StatefulWidget {
  const WirelessDebugToggler({Key? key}) : super(key: key);

  @override
  State<WirelessDebugToggler> createState() => _WirelessDebugTogglerState();
}

class _WirelessDebugTogglerState extends State<WirelessDebugToggler> {
  bool _isDebuggingEnabled = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkDebuggingStatus();
  }

  Future<void> _checkDebuggingStatus() async {
    // Note: Due to Android security restrictions, we can't directly check
    // if wireless debugging is enabled programmatically.
    // We'll set an initial value and let the user handle enabling it.
    setState(() {
      _isLoading = false;
      // Default to false since we can't programmatically check
      _isDebuggingEnabled = false;
    });
  }

  Future<void> _openDeveloperSettings() async {
    try {
      // Using method channel to open developer settings
      const platform = MethodChannel('dev.buddy.settings');
      await platform.invokeMethod('openDeveloperSettings');
    } catch (e) {
      // Fallback implementation using URL launcher approach
      _openDeveloperSettingsFallback();
    }
  }

  // Fallback implementation using URL launching
  void _openDeveloperSettingsFallback() {
    // Show a dialog with instructions since direct access isn't available
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Aktifkan Wireless Debugging'),
          content: Text(
            'Silakan aktifkan Wireless Debugging secara manual:\\n\\n' +
            '1. Buka Pengaturan\\n' +
            '2. Pilih \"Opsi Developer\" (Developer Options)\\n' +
            '3. Aktifkan \"Wireless Debugging\"\\n\\n' +
            'Pada beberapa perangkat, Anda mungkin perlu mengetuk \"Opsi Developer\" beberapa kali untuk mengaktifkannya terlebih dahulu.'
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4.0,
      margin: EdgeInsets.all(16.0),
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status Wireless Debugging',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.0),
            if (_isLoading)
              Row(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(width: 12.0),
                  Text('Memeriksa status...'),
                ],
              )
            else
              Row(
                children: [
                  Icon(
                    _isDebuggingEnabled ? Icons.check_circle : Icons.cancel,
                    size: 24.0,
                    color: _isDebuggingEnabled ? Colors.green : Colors.red,
                  ),
                  SizedBox(width: 8.0),
                  Text(
                    _isDebuggingEnabled ? 'Aktif' : 'Tidak Aktif',
                    style: TextStyle(
                      fontSize: 16.0,
                      color: _isDebuggingEnabled ? Colors.green : Colors.red,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            SizedBox(height: 16.0),
            if (!_isDebuggingEnabled)
              ElevatedButton.icon(
                onPressed: _openDeveloperSettings,
                icon: Icon(Icons.settings),
                label: Text('Aktifkan Sekarang'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }
}