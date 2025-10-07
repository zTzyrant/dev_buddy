import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

class Transaction {
  final String id;
  final String type; // 'income' or 'expense'
  final double amount;
  final String note;
  final String description;
  final DateTime date;

  Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.note,
    required this.description,
    required this.date,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'note': note,
      'description': description,
      'date': date.toIso8601String(),
    };
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      type: json['type'],
      amount: json['amount'].toDouble(),
      note: json['note'],
      description: json['description'] ?? '',
      date: DateTime.parse(json['date']),
    );
  }
}

class DeletedTransaction {
  final String id;
  final Transaction transaction;
  final DateTime deletedAt;
  final String reason;

  DeletedTransaction({
    required this.id,
    required this.transaction,
    required this.deletedAt,
    this.reason = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transaction': transaction.toJson(),
      'deletedAt': deletedAt.toIso8601String(),
      'reason': reason,
    };
  }

  factory DeletedTransaction.fromJson(Map<String, dynamic> json) {
    return DeletedTransaction(
      id: json['id'],
      transaction: Transaction.fromJson(json['transaction']),
      deletedAt: DateTime.parse(json['deletedAt']),
      reason: json['reason'] ?? '',
    );
  }
}

class CashflowService {
  static const String _transactionsKey = 'transactions';
  static const String _notesKey = 'transaction_notes';
  static const String _deletedTransactionsKey = 'deleted_transactions';

  // Save a transaction
  static Future<void> saveTransaction(Transaction transaction) async {
    final prefs = await SharedPreferences.getInstance();
    final transactions = await getTransactions();
    transactions.add(transaction);

    final transactionsJson = transactions.map((t) => t.toJson()).toList();
    await prefs.setString(_transactionsKey, json.encode(transactionsJson));

    // Update recent notes
    await _updateRecentNotes(transaction.note);
  }

  // Get all transactions
  static Future<List<Transaction>> getTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final transactionsString = prefs.getString(_transactionsKey);

    if (transactionsString == null) return [];

    try {
      final List<dynamic> transactionsJson = json.decode(transactionsString);
      return transactionsJson.map((json) => Transaction.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  // Get transactions by type (income/expense)
  static Future<List<Transaction>> getTransactionsByType(String type) async {
    final transactions = await getTransactions();
    return transactions.where((t) => t.type == type).toList();
  }

  // Get financial summary
  static Future<Map<String, double?>> getFinancialSummary() async {
    final transactions = await getTransactions();
    double income = 0.0;
    double expenses = 0.0;

    for (final transaction in transactions) {
      if (transaction.type == 'income') {
        income += transaction.amount;
      } else {
        expenses += transaction.amount;
      }
    }

    return {
      'income': income,
      'expenses': expenses,
      'balance': income - expenses,
    };
  }

  // Get transaction by ID
  static Future<Transaction?> getTransactionById(String transactionId) async {
    final transactions = await getTransactions();
    try {
      return transactions.firstWhere((t) => t.id == transactionId);
    } catch (e) {
      return null;
    }
  }

  // Delete a transaction with history
  static Future<void> deleteTransaction(String transactionId, {String reason = ''}) async {
    final prefs = await SharedPreferences.getInstance();
    final transactions = await getTransactions();

    // Find the transaction to delete
    final transactionIndex = transactions.indexWhere((t) => t.id == transactionId);
    if (transactionIndex == -1) return;

    final transaction = transactions[transactionIndex];

    // Add to deleted history
    await _addToDeletedHistory(transaction, reason);

    // Remove from active transactions
    transactions.removeAt(transactionIndex);
    final transactionsJson = transactions.map((t) => t.toJson()).toList();
    await prefs.setString(_transactionsKey, json.encode(transactionsJson));
  }

  // Add transaction to deleted history
  static Future<void> _addToDeletedHistory(Transaction transaction, String reason) async {
    final prefs = await SharedPreferences.getInstance();
    final deletedTransactions = await getDeletedTransactions();

    final deletedTransaction = DeletedTransaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      transaction: transaction,
      deletedAt: DateTime.now(),
      reason: reason,
    );

    deletedTransactions.add(deletedTransaction);

    // Keep only last 100 deleted transactions
    if (deletedTransactions.length > 100) {
      deletedTransactions.removeRange(0, deletedTransactions.length - 100);
    }

    final deletedJson = deletedTransactions.map((dt) => dt.toJson()).toList();
    await prefs.setString(_deletedTransactionsKey, json.encode(deletedJson));
  }

  // Get all deleted transactions
  static Future<List<DeletedTransaction>> getDeletedTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final deletedString = prefs.getString(_deletedTransactionsKey);

    if (deletedString == null) return [];

    try {
      final List<dynamic> deletedJson = json.decode(deletedString);
      return deletedJson.map((json) => DeletedTransaction.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  // Restore a deleted transaction
  static Future<void> restoreTransaction(String deletedTransactionId) async {
    final prefs = await SharedPreferences.getInstance();
    final deletedTransactions = await getDeletedTransactions();

    // Find the deleted transaction
    final deletedIndex = deletedTransactions.indexWhere((dt) => dt.id == deletedTransactionId);
    if (deletedIndex == -1) return;

    final deletedTransaction = deletedTransactions[deletedIndex];

    // Restore the transaction
    await saveTransaction(deletedTransaction.transaction);

    // Remove from deleted history
    deletedTransactions.removeAt(deletedIndex);
    final deletedJson = deletedTransactions.map((dt) => dt.toJson()).toList();
    await prefs.setString(_deletedTransactionsKey, json.encode(deletedJson));
  }

  // Permanently delete from history
  static Future<void> permanentlyDeleteTransaction(String deletedTransactionId) async {
    final prefs = await SharedPreferences.getInstance();
    final deletedTransactions = await getDeletedTransactions();

    deletedTransactions.removeWhere((dt) => dt.id == deletedTransactionId);

    final deletedJson = deletedTransactions.map((dt) => dt.toJson()).toList();
    await prefs.setString(_deletedTransactionsKey, json.encode(deletedJson));
  }

  // Get recent transaction notes
  static Future<List<String>> getRecentNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final notesString = prefs.getString(_notesKey);

    if (notesString == null) {
      // Default notes
      return ['buying mcd', 'lunch', 'dinner', 'transportation', 'shopping'];
    }

    try {
      final List<dynamic> notesJson = json.decode(notesString);
      return List<String>.from(notesJson);
    } catch (e) {
      return ['buying mcd', 'lunch', 'dinner', 'transportation', 'shopping'];
    }
  }

  // Update recent notes when a new transaction is added
  static Future<void> _updateRecentNotes(String note) async {
    if (note.trim().isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final notes = await getRecentNotes();

    // Remove if already exists and add to beginning
    notes.remove(note);
    notes.insert(0, note);

    // Keep only the last 10 notes
    if (notes.length > 10) {
      notes.removeRange(10, notes.length);
    }

    await prefs.setString(_notesKey, json.encode(notes));
  }

  // Add a custom note
  static Future<void> addCustomNote(String note) async {
    await _updateRecentNotes(note);
  }

  // Format currency
  static String formatCurrency(double amount) {
    return 'Rp ${amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    )}';
  }

  // Parse currency string to double
  static double parseCurrency(String currencyString) {
    final cleanString = currencyString
        .replaceAll('Rp ', '')
        .replaceAll('.', '')
        .replaceAll(',', '');
    return double.tryParse(cleanString) ?? 0.0;
  }

  // Export transactions to JSON
  static Future<Map<String, dynamic>> getExportData() async {
    final transactions = await getTransactions();
    final notes = await getRecentNotes();

    final exportData = {
      'version': '1.0',
      'exportDate': DateTime.now().toIso8601String(),
      'app': 'DevBuddy Cashflow',
      'data': {
        'transactions': transactions.map((t) => t.toJson()).toList(),
        'recentNotes': notes,
      },
      'summary': await getFinancialSummary(),
    };

    return exportData;
  }

  // Save export data to file
  static Future<File> saveExportDataToFile() async {
    final data = await getExportData();
    final jsonString = const JsonEncoder.withIndent('  ').convert(data);

    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final fileName = 'cashflow_backup_$timestamp.json';
    final file = File('${directory.path}/$fileName');

    await file.writeAsString(jsonString);
    return file;
  }

  // Share transaction data
  static Future<void> shareData() async {
    try {
      final file = await saveExportDataToFile();
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'DevBuddy Cashflow Data Backup',
        text: 'Here is my DevBuddy cashflow data backup exported on ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
      );
    } catch (e) {
      throw Exception('Failed to share data: $e');
    }
  }

  // Import transactions from file
  static Future<Map<String, dynamic>> importData(FilePickerResult result) async {
    if (result.files.single.path == null) {
      throw Exception('No file selected');
    }

    try {
      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      final importData = json.decode(jsonString);

      // Validate data structure
      if (!_validateImportData(importData)) {
        throw Exception('Invalid data format');
      }

      return importData;
    } catch (e) {
      throw Exception('Failed to import data: $e');
    }
  }

  // Validate imported data structure
  static bool _validateImportData(dynamic data) {
    if (data is! Map<String, dynamic>) return false;
    if (!data.containsKey('data')) return false;
    if (!data['data'].containsKey('transactions')) return false;

    final transactions = data['data']['transactions'];
    if (transactions is! List) return false;

    // Validate each transaction
    for (final transaction in transactions) {
      if (transaction is! Map<String, dynamic>) return false;
      final requiredKeys = ['id', 'type', 'amount', 'note', 'date'];
      for (final key in requiredKeys) {
        if (!transaction.containsKey(key)) {
          return false;
        }
      }
    }

    return true;
  }

  // Restore data from import
  static Future<void> restoreData(Map<String, dynamic> importData) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Clear existing data (optional - you might want to merge instead)
      // await prefs.remove(_transactionsKey);
      // await prefs.remove(_notesKey);

      // Restore transactions
      if (importData['data'].containsKey('transactions')) {
        final transactionsJson = importData['data']['transactions'];
        await prefs.setString(_transactionsKey, json.encode(transactionsJson));
      }

      // Restore recent notes
      if (importData['data'].containsKey('recentNotes')) {
        final notesJson = importData['data']['recentNotes'];
        await prefs.setString(_notesKey, json.encode(notesJson));
      }

    } catch (e) {
      throw Exception('Failed to restore data: $e');
    }
  }

  // Get backup history (list of backup files)
  static Future<List<File>> getBackupHistory() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final files = await directory.list().where(
        (entity) => entity is File && entity.path.endsWith('.json') && entity.path.contains('cashflow_backup_')
      ).cast<File>().toList();

      // Sort by modification time (newest first)
      files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

      return files;
    } catch (e) {
      return [];
    }
  }

  // Delete backup file
  static Future<void> deleteBackupFile(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete backup: $e');
    }
  }
}