import 'package:flutter/material.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:dev_buddy/services/cashflow_service.dart';
import 'package:intl/intl.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({Key? key}) : super(key: key);

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isLoading = false;
  List<File> _backupFiles = [];

  @override
  void initState() {
    super.initState();
    _loadBackupHistory();
  }

  Future<void> _loadBackupHistory() async {
    final files = await CashflowService.getBackupHistory();
    setState(() {
      _backupFiles = files;
    });
  }

  Future<void> _exportData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await CashflowService.shareData();
      await _loadBackupHistory();
      _showSuccessSnackBar('Data exported successfully!');
    } catch (e) {
      _showErrorSnackBar('Failed to export data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _importData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null) {
        final importData = await CashflowService.importData(result);

        // Show confirmation dialog
        final confirmed = await _showImportConfirmationDialog(importData);
        if (confirmed == true) {
          await CashflowService.restoreData(importData);
          await _loadBackupHistory();
          _showSuccessSnackBar('Data imported successfully!');
        }
      }
    } catch (e) {
      _showErrorSnackBar('Failed to import data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<bool?> _showImportConfirmationDialog(Map<String, dynamic> importData) async {
    final transactions = importData['data']['transactions'] as List;
    final notes = importData['data']['recentNotes'] as List;

    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Data Confirmation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('This file contains:'),
            const SizedBox(height: 8),
            Text('• ${transactions.length} transactions'),
            Text('• ${notes.length} recent notes'),
            const SizedBox(height: 16),
            const Text(
              'This will add the data to your existing transactions. Continue?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteBackup(File file) async {
    try {
      await CashflowService.deleteBackupFile(file);
      await _loadBackupHistory();
      _showSuccessSnackBar('Backup deleted successfully!');
    } catch (e) {
      _showErrorSnackBar('Failed to delete backup: $e');
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Data Management Section
                _buildSectionTitle('Data Management'),
                const SizedBox(height: 16),

                // Export/Import buttons
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        'Export Data',
                        Icons.upload_file,
                        Colors.blue,
                        _exportData,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildActionButton(
                        'Import Data',
                        Icons.download,
                        Colors.green,
                        _importData,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Backup History Section
                _buildSectionTitle('Backup History'),
                const SizedBox(height: 16),

                _backupFiles.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(32),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.history, size: 48, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No backup files found',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Export your data to create backups',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _backupFiles.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final file = _backupFiles[index];
                        return _buildBackupItem(file);
                      },
                    ),
                const SizedBox(height: 24),

                // Info Section
                _buildSectionTitle('About'),
                const SizedBox(height: 16),
                _buildInfoCard(),
              ],
            ),
          ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: _isLoading ? null : onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildBackupItem(File file) {
    final fileName = file.path.split('/').last;
    final modifiedDate = file.statSync().modified;
    final formattedDate = DateFormat('dd MMM yyyy, HH:mm').format(modifiedDate);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.insert_drive_file,
            color: Theme.of(context).primaryColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formattedDate,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _deleteBackup(file),
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'Delete backup',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).primaryColor.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info,
                color: Theme.of(context).primaryColor,
              ),
              const SizedBox(width: 8),
              const Text(
                'DevBuddy Cashflow',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            '• Data is stored locally on your device',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            '• Export backups regularly to prevent data loss',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            '• Share backups via email, cloud storage, or messaging apps',
            style: TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            '• Import data from other devices or restore from backups',
            style: TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }
}