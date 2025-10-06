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
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {});
        },
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              CashflowHeader(),
              QuickActions(),
              TransactionHistory(),
            ],
          ),
        ),
      ),
    );
  }
}