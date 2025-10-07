import 'package:flutter/material.dart';
import 'package:dev_buddy/cashflow/components/cashflow_header.dart';
import 'package:dev_buddy/cashflow/components/quick_actions.dart';
import 'package:dev_buddy/cashflow/components/transaction_history.dart';

class CashflowPage extends StatefulWidget {
  const CashflowPage({Key? key}) : super(key: key);

  @override
  State<CashflowPage> createState() => _CashflowPageState();
}

class _CashflowPageState extends State<CashflowPage> {
  final List<VoidCallback> _refreshCallbacks = [];

  void _addRefreshCallback(VoidCallback callback) {
    _refreshCallbacks.add(callback);
  }

  Future<void> _refreshData() async {
    setState(() {});
    for (final callback in _refreshCallbacks) {
      callback();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              CashflowHeader(
                onInitialized: _addRefreshCallback,
              ),
              QuickActions(onRefresh: _refreshData),
              TransactionHistory(
                onInitialized: _addRefreshCallback,
              ),
            ],
          ),
        ),
      ),
    );
  }
}