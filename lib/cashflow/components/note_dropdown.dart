import 'package:flutter/material.dart';
import 'package:dev_buddy/services/cashflow_service.dart';

class NoteDropdown extends StatefulWidget {
  final String selectedNote;
  final Function(String) onNoteChanged;

  const NoteDropdown({
    Key? key,
    required this.selectedNote,
    required this.onNoteChanged,
  }) : super(key: key);

  @override
  State<NoteDropdown> createState() => _NoteDropdownState();
}

class _NoteDropdownState extends State<NoteDropdown> {
  List<String> _notes = [];
  List<String> _filteredNotes = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customNoteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _searchController.addListener(_filterNotes);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterNotes);
    _searchController.dispose();
    _customNoteController.dispose();
    super.dispose();
  }

  void _filterNotes() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredNotes = List<String>.from(_notes);
      } else {
        _filteredNotes = _notes.where((note) =>
          note.toLowerCase().contains(query)
        ).toList();
      }
    });
  }

  Future<void> _loadNotes() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final notes = await CashflowService.getRecentNotes();
      setState(() {
        _notes = notes;
        _filteredNotes = List<String>.from(notes);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _notes = ['buying mcd', 'lunch', 'dinner', 'transportation', 'shopping'];
        _filteredNotes = List<String>.from(_notes);
        _isLoading = false;
      });
    }
  }

  void _showAddNoteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Custom Note'),
        content: TextFormField(
          controller: _customNoteController,
          decoration: const InputDecoration(
            hintText: 'Enter a new note...',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _customNoteController.clear();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final note = _customNoteController.text.trim();
              if (note.isNotEmpty) {
                await CashflowService.addCustomNote(note);
                await _loadNotes();
                widget.onNoteChanged(note);
                Navigator.pop(context);
                _customNoteController.clear();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showSearchableBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Transaction Note',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Search field
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search notes...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Add new note button
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _showAddNoteDialog();
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add New Note'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredNotes.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No notes found',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Try a different search term',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredNotes.length,
                      itemBuilder: (context, index) {
                        final note = _filteredNotes[index];
                        return ListTile(
                          title: Text(note),
                          trailing: widget.selectedNote == note
                            ? Icon(Icons.check_circle, color: Theme.of(context).primaryColor)
                            : null,
                          onTap: () {
                            widget.onNoteChanged(note);
                            Navigator.pop(context);
                          },
                          selected: widget.selectedNote == note,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Transaction Note',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _showSearchableBottomSheet,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.selectedNote,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                Icon(
                  Icons.search,
                  color: Theme.of(context).primaryColor,
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: Colors.grey[600],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap to search or select a note',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontStyle: FontStyle.italic,
          ),
        ),
        if (_notes.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildRecentNotesChips(),
        ],
      ],
    );
  }

  Widget _buildRecentNotesChips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Notes',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _notes.take(5).map((note) {
            final isSelected = note == widget.selectedNote;
            return ActionChip(
              label: Text(
                note,
                style: TextStyle(
                  color: isSelected ? Colors.white : Theme.of(context).primaryColor,
                  fontSize: 12,
                ),
              ),
              backgroundColor: isSelected
                ? Theme.of(context).primaryColor
                : Theme.of(context).primaryColor.withOpacity(0.1),
              onPressed: () {
                widget.onNoteChanged(note);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}