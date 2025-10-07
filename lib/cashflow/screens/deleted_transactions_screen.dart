import 'package:flutter/material.dart';
import 'package:dev_buddy/services/cashflow_service.dart';
import 'package:intl/intl.dart';

class DeletedTransactionsScreen extends StatefulWidget {
  const DeletedTransactionsScreen({Key? key}) : super(key: key);

  @override
  State<DeletedTransactionsScreen> createState() => _DeletedTransactionsScreenState();
}

class _DeletedTransactionsScreenState extends State<DeletedTransactionsScreen> {
  List<DeletedTransaction> _deletedTransactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDeletedTransactions();
  }

  Future<void> _loadDeletedTransactions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final deletedTransactions = await CashflowService.getDeletedTransactions();
      setState(() {
        _deletedTransactions = deletedTransactions.reversed.toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _deletedTransactions = [];
        _isLoading = false;
      });
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy, HH:mm').format(date);
  }

  String _formatCurrency(double amount) {
    return CashflowService.formatCurrency(amount);
  }

  Future<void> _restoreTransaction(DeletedTransaction deletedTransaction) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pulihkan Transaksi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Apakah Anda yakin ingin memulihkan transaksi ini?'),
            const SizedBox(height: 16),
            Text(
              'Catatan: ${deletedTransaction.transaction.note}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Jumlah: ${_formatCurrency(deletedTransaction.transaction.amount)}'),
            Text('Dihapus pada: ${_formatDate(deletedTransaction.deletedAt)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await CashflowService.restoreTransaction(deletedTransaction.id);
      await _loadDeletedTransactions();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi berhasil dipulihkan'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _permanentlyDeleteTransaction(DeletedTransaction deletedTransaction) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Permanen'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus transaksi ini secara permanen? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await CashflowService.permanentlyDeleteTransaction(deletedTransaction.id);
      await _loadDeletedTransactions();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi dihapus secara permanen'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Terhapus'),
        backgroundColor: Colors.red.shade50,
        foregroundColor: Colors.red.shade700,
      ),
      body: RefreshIndicator(
        onRefresh: _loadDeletedTransactions,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _deletedTransactions.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.history,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Tidak ada riwayat terhapus',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Transaksi yang Anda hapus akan muncul di sini',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _deletedTransactions.length,
                    itemBuilder: (context, index) {
                      final deletedTransaction = _deletedTransactions[index];
                      return _buildDeletedTransactionCard(deletedTransaction);
                    },
                  ),
      ),
    );
  }

  Widget _buildDeletedTransactionCard(DeletedTransaction deletedTransaction) {
    final transaction = deletedTransaction.transaction;
    final isIncome = transaction.type == 'income';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300, width: 0.5),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.delete_outline,
                  color: Colors.grey.shade600,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatDate(deletedTransaction.deletedAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isIncome ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                    color: isIncome ? Colors.green : Colors.red,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.note,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(transaction.date),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatCurrency(transaction.amount),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isIncome ? Colors.green : Colors.red,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Restore button
                        InkWell(
                          onTap: () => _restoreTransaction(deletedTransaction),
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Icon(
                              Icons.restore,
                              size: 14,
                              color: Colors.green.shade600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Permanent delete button
                        InkWell(
                          onTap: () => _permanentlyDeleteTransaction(deletedTransaction),
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Icon(
                              Icons.delete_forever,
                              size: 14,
                              color: Colors.red.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}