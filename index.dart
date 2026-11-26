import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================================
// CUSTOMIZATION ZONE: BULLSEYE SETUP
// ============================================================================
const String appTitle = 'BullsEye';
const String itemNoun = 'Goal';
const String inputHintText = 'Enter a new study target...';
const IconData itemIcon = Icons.flag_outlined;
const Color themeColor = Color(0xFF64748B); // Slate Grey

final List<String> defaultStarterItems = [
  'Score 90+ in Physics Midterm',
  'Complete 30 Math Olympiad problems',
];

// ============================================================================
// MAIN APP CODE
// ============================================================================
void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: TeamCrudScreen(),
  ));
}

class TeamCrudScreen extends StatefulWidget {
  const TeamCrudScreen({super.key});

  @override
  State<TeamCrudScreen> createState() => _TeamCrudScreenState();
}

class _TeamCrudScreenState extends State<TeamCrudScreen> {
  String _userName = 'Guest';
  List<String> _items = [];

  final TextEditingController _itemInputController = TextEditingController();
  final TextEditingController _nameInputController = TextEditingController();

  static const String _userNameKey = 'user_name';
  static const String _itemsKey = 'team_items_list';

  @override
  void initState() {
    super.initState();
    _loadAllSavedData();
  }

  Future<void> _loadAllSavedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String savedName = prefs.getString(_userNameKey) ?? 'Guest';
      final List<String>? savedItems = prefs.getStringList(_itemsKey);

      setState(() {
        _userName = savedName;
        _items = (savedItems != null && savedItems.isNotEmpty)
            ? savedItems
            : List<String>.from(defaultStarterItems);
      });
    } catch (e) {
      setState(() {
        _items = List<String>.from(defaultStarterItems);
      });
    }
  }

  Future<void> _saveUserName(String newName) async {
    final cleanName = newName.trim();
    if (cleanName.isEmpty) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userNameKey, cleanName);
    } catch (_) {}

    setState(() {
      _userName = cleanName;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile updated: Welcome, $cleanName!'),
          backgroundColor: themeColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _addItem() async {
    final String text = _itemInputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _items.add(text);
    });

    _itemInputController.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_itemsKey, _items);
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added $itemNoun: "$text"'),
          backgroundColor: themeColor,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _deleteItem(int index) async {
    final String removedText = _items[index];

    setState(() {
      _items.removeAt(index);
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_itemsKey, _items);
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted $itemNoun: "$removedText"'),
          backgroundColor: const Color(0xFFEF4444),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _showChangeNameDialog() {
    _nameInputController.text = _userName == 'Guest' ? '' : _userName;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Update Profile Name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This tests Week 14 Local Storage. Your app remembers this name even after you restart the phone emulator!',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameInputController,
              decoration: const InputDecoration(
                labelText: 'Your Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _saveUserName(_nameInputController.text);
            },
            style: ElevatedButton.styleFrom(backgroundColor: themeColor, foregroundColor: Colors.white),
            child: const Text('Save to Storage'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _itemInputController.dispose();
    _nameInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F2EC),
      appBar: AppBar(
        title: Text(appTitle),
        backgroundColor: themeColor,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            tooltip: 'Change Profile Name (Week 14)',
            onPressed: _showChangeNameDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: themeColor.withOpacity(0.3), width: 1.5),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: themeColor.withOpacity(0.15),
                      foregroundColor: themeColor,
                      child: const Icon(Icons.person),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Logged In: $_userName',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const Text(
                            'Saved in phone disk (Week 14 Local Storage)',
                            style: TextStyle(fontSize: 11, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _showChangeNameDialog,
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit', style: TextStyle(fontSize: 12)),
                      style: TextButton.styleFrom(foregroundColor: themeColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _itemInputController,
                        decoration: InputDecoration(
                          hintText: inputHintText,
                          prefixIcon: Icon(itemIcon, color: themeColor),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                        onSubmitted: (_) => _addItem(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _addItem,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text('Add $itemNoun'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Active ${itemNoun}s (${_items.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  Text(
                    'Tap trash can to delete',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(itemIcon, size: 56, color: Colors.black26),
                            const SizedBox(height: 12),
                            Text(
                              'No ${itemNoun.toLowerCase()}s in your list yet.',
                              style: const TextStyle(fontSize: 15, color: Colors.black54),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Type above and tap "Add $itemNoun"',
                              style: const TextStyle(fontSize: 12, color: Colors.black38),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: themeColor.withOpacity(0.12),
                                foregroundColor: themeColor,
                                child: Icon(itemIcon, size: 20),
                              ),
                              title: Text(
                                item,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              subtitle: Text(
                                '${itemNoun} #${index + 1}',
                                style: const TextStyle(fontSize: 11, color: Colors.black45),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                                tooltip: 'Delete this item',
                                onPressed: () => _deleteItem(index),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}