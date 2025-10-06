import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ADBCommandSnippet extends StatefulWidget {
  final String? ipAddress;
  const ADBCommandSnippet({Key? key, this.ipAddress}) : super(key: key);

  @override
  State<ADBCommandSnippet> createState() => _ADBCommandSnippetState();
}

class _ADBCommandSnippetState extends State<ADBCommandSnippet> {
  bool _isCopied = false;

  String get _adbCommand {
    if (widget.ipAddress != null && widget.ipAddress!.isNotEmpty) {
      return 'adb connect ${widget.ipAddress}:5555';
    }
    return 'Hubungkan ke WiFi untuk melihat perintah.';
  }

  Future<void> _copyToClipboard() async {
    if (widget.ipAddress != null && widget.ipAddress!.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: _adbCommand));
      setState(() {
        _isCopied = true;
      });
      
      // Reset the copied status after 2 seconds
      Future.delayed(Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _isCopied = false;
          });
        }
      });
      
      // Show snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Perintah disalin!'),
            duration: Duration(seconds: 1),
          ),
        );
      }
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
              'Perintah untuk Terminal',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 12.0),
            Container(
              padding: EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(
                  color: Colors.grey[300]!,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    _adbCommand,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16.0,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[800],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.0),
            ElevatedButton.icon(
              onPressed: widget.ipAddress != null && widget.ipAddress!.isNotEmpty
                  ? _copyToClipboard
                  : null,
              icon: Icon(_isCopied ? Icons.check : Icons.copy),
              label: Text(_isCopied ? 'Tersalin!' : 'Salin Perintah'),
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