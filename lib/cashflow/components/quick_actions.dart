import 'package:flutter/material.dart';
import 'package:dev_buddy/cashflow/screens/add_transaction_screen.dart';
import 'package:dev_buddy/cashflow/screens/deleted_transactions_screen.dart';

class QuickActions extends StatelessWidget {
  final VoidCallback? onRefresh;

  const QuickActions({Key? key, this.onRefresh}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  context,
                  'Add Income',
                  Icons.add_circle,
                  Colors.green,
                  () => _navigateToAddTransaction(context, 'income'),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _buildActionButton(
                  context,
                  'Add Expense',
                  Icons.remove_circle,
                  Colors.red,
                  () => _navigateToAddTransaction(context, 'expense'),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _buildActionButton(
                  context,
                  'Deleted History',
                  Icons.history,
                  Colors.orange,
                  () => _navigateToDeletedHistory(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 30, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToAddTransaction(BuildContext context, String type) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(initialType: type),
      ),
    );
    onRefresh?.call();
  }

  void _navigateToDeletedHistory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DeletedTransactionsScreen(),
      ),
    );
  }
}
