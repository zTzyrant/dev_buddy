import 'package:flutter/material.dart';

class Footer extends StatelessWidget {
  const Footer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16.0),
      child: Column(
        children: [
          Divider(),
          SizedBox(height: 8.0),
          Text(
            'DevBuddy - Debugging Helper',
            style: TextStyle(
              fontSize: 14.0,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 4.0),
          Text(
            'Memudahkan proses debugging aplikasi Android Anda',
            style: TextStyle(
              fontSize: 12.0,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }
}