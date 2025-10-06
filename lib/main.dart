import 'package:flutter/material.dart';
import 'package:dev_buddy/main_navigation.dart';

void main() {
  runApp(const DevBuddyApp());
}

class DevBuddyApp extends StatelessWidget {
  const DevBuddyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DevBuddy & Cashflow',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const MainNavigation(),
      debugShowCheckedModeBanner: false,
    );
  }
}