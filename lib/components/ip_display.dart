import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:wifi_iot/wifi_iot.dart';

class IPDisplay extends StatefulWidget {
  final Function(String?)? onIPUpdate;
  const IPDisplay({Key? key, this.onIPUpdate}) : super(key: key);

  @override
  State<IPDisplay> createState() => _IPDisplayState();
}

class _IPDisplayState extends State<IPDisplay> {
  String? _ipAddress;
  String? _ssid;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadIPInfo();
  }

  Future<void> _loadIPInfo() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Check connectivity first - this returns List<ConnectivityResult>
      List<ConnectivityResult> connectivityResults = await Connectivity().checkConnectivity();
      
      // Check if wifi is available by verifying it's in the list of results
      bool isWifi = connectivityResults.contains(ConnectivityResult.wifi);
      
      if (isWifi) {
        // Get WiFi SSID
        _ssid = await WiFiForIoTPlugin.getSSID() ?? 'Unknown';
        
        // Get IP address
        String? ip = await WiFiForIoTPlugin.getIP();
        _ipAddress = ip;
        
        // Notify parent widget about IP update
        if (widget.onIPUpdate != null) {
          widget.onIPUpdate!(ip);
        }
      } else {
        _error = 'Tidak terhubung ke jaringan WiFi. Silakan hubungkan perangkat Anda.';
        _ipAddress = null;
        _ssid = null;
        
        // Notify parent widget about IP update (null)
        if (widget.onIPUpdate != null) {
          widget.onIPUpdate!(null);
        }
      }
    } catch (e) {
      _error = 'Gagal mendapatkan informasi jaringan: ${e.toString()}';
      _ipAddress = null;
      _ssid = null;
      
      // Notify parent widget about IP update (null)
      if (widget.onIPUpdate != null) {
        widget.onIPUpdate!(null);
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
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
              'Alamat IP Perangkat Anda',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.0),
            if (_isLoading)
              Center(
                child: CircularProgressIndicator(),
              )
            else if (_error != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Colors.red,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  SizedBox(height: 8.0),
                  ElevatedButton.icon(
                    onPressed: _loadIPInfo,
                    icon: Icon(Icons.refresh),
                    label: Text('Refresh'),
                  ),
                ],
              )
            else if (_ipAddress != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _ipAddress!,
                    style: TextStyle(
                      fontSize: 24.0,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  SizedBox(height: 8.0),
                  Text(
                    'Terhubung ke $_ssid',
                    style: TextStyle(
                      fontSize: 14.0,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 8.0),
                  ElevatedButton.icon(
                    onPressed: _loadIPInfo,
                    icon: Icon(Icons.refresh),
                    label: Text('Refresh'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}