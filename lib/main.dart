import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'firebase_options.dart';

void main() async {
  // Ensure Flutter bindings are initialized.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ShoppingApp());
}

// --- Data Model ---
class ShoppingItem {
  String id;
  String name;
  bool isInList;
  bool isDone;
  bool isMissing;
  double amount;
  String unit;
  String category;

  ShoppingItem({
    required this.id,
    required this.name,
    this.isInList = true,
    this.isDone = false,
    this.isMissing = false,
    this.amount = 1.0,
    this.unit = "יח'",
    this.category = "כללי",
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'isInList': isInList,
        'isDone': isDone,
        'isMissing': isMissing,
        'amount': amount,
        'unit': unit,
        'category': category,
      };

  factory ShoppingItem.fromSnapshot(String id, Map<dynamic, dynamic> data) {
    return ShoppingItem(
      id: id,
      name: data['name'] ?? '',
      isInList: data['isInList'] ?? false,
      isDone: data['isDone'] ?? false,
      isMissing: data['isMissing'] ?? false,
      amount: (data['amount'] ?? 1.0).toDouble(),
      unit: data['unit'] ?? "יח'",
      category: data['category'] ?? "כללי",
    );
  }
}

// --- Constants ---
const List<String> categories = [
  "ירקות ופירות",
  "בשר ודגים",
  "מוצרי חלב וביצים",
  "מאפים ולחמים",
  "קפואים",
  "שימורים",
  "מוצרים יבשים",
  "חטיפים ומתוקים",
  "שתיה",
  "ניקיון ובית",
  "כללי"
];
const List<String> units = ["יח'", "ק'ג", "גרם", "ליטר", "מ'ל", "חבילה"];

// --- Main App Widget ---
class ShoppingApp extends StatelessWidget {
  const ShoppingApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = GoogleFonts.assistantTextTheme(Theme.of(context).textTheme);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        textTheme: textTheme.copyWith(
          titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          headlineSmall: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          titleTextStyle: GoogleFonts.assistant(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
        ),
        tabBarTheme: const TabBarThemeData(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
        ),
      ),
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const ShoppingTabsScreen(),
    );
  }
}

// --- Main Screen ---
class ShoppingTabsScreen extends StatefulWidget {
  const ShoppingTabsScreen({super.key});

  @override
  State<ShoppingTabsScreen> createState() => _ShoppingTabsScreenState();
}

class _ShoppingTabsScreenState extends State<ShoppingTabsScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("families/family_123/items");

  void _saveToCloud(ShoppingItem item) {
    _dbRef.child(item.id).update(item.toJson());
  }

  void _deleteFromCloud(ShoppingItem item) {
    _dbRef.child(item.id).remove();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Center(child: Text("הסופר המשפחתי")),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.shopping_cart), text: "הרשימה"),
            Tab(icon: Icon(Icons.shelves), text: "הקטלוג"),
          ]),
        ),
        body: StreamBuilder(
          stream: _dbRef.onValue,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return const Center(child: Text("שגיאה בחיבור לענן"));
            if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    "הקטלוג ריק. הוסיפו מוצר ראשון דרך כפתור ה-'+' למטה!",
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              );
            }

            final data = snapshot.data!.snapshot.value as Map;
            final items = data.entries.map((e) => ShoppingItem.fromSnapshot(e.key, e.value as Map)).toList();

            return TabBarView(children: [
              ShoppingList(items: items, onSave: _saveToCloud),
              CatalogList(
                  items: items,
                  onSave: _saveToCloud,
                  onEdit: (item) => _showItemDialog(item: item),
                  onDelete: (item) => _showDeleteConfirmation(item)),
            ]);
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showItemDialog(), // Updated call
          tooltip: 'הוסף מוצר חדש',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  // --- Delete Confirmation Dialog ---
  void _showDeleteConfirmation(ShoppingItem item) {
    showDialog(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text("אישור מחיקה"),
              content: Text("האם אתה בטוח שברצונך למחוק את '${item.name}'?"),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("ביטול")),
                TextButton(
                  onPressed: () {
                    _deleteFromCloud(item);
                    Navigator.pop(context);
                  },
                  child: const Text("מחק", style: TextStyle(color: Colors.red)),
                ),
              ],
            ));
  }

  // --- Add/Edit Item Dialog ---
  void _showItemDialog({ShoppingItem? item}) {
    final formKey = GlobalKey<FormState>();
    final isEditing = item != null;

    String name = item?.name ?? "";
    String selectedCat = item?.category ?? "כללי";
    String selectedUnit = item?.unit ?? "יח'";
    double amount = item?.amount ?? 1.0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditing ? "עריכת מוצר" : "הוספת מוצר חדש לקטלוג"),
        content: StatefulBuilder(
          builder: (context, setDialogState) => Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: name,
                    onChanged: (val) => name = val,
                    decoration: const InputDecoration(hintText: "שם המוצר", labelText: "שם"),
                    validator: (value) => (value == null || value.isEmpty) ? 'חובה למלא שם' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          initialValue: amount.toString(),
                          keyboardType: TextInputType.number,
                          onChanged: (val) => amount = double.tryParse(val) ?? 1.0,
                          decoration: const InputDecoration(labelText: "כמות"),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'חובה';
                            if (double.tryParse(value) == null) return 'מספר לא תקין';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedUnit,
                          items: units.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                          onChanged: (val) => setDialogState(() => selectedUnit = val!),
                          decoration: const InputDecoration(labelText: "יחידה"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCat,
                    isExpanded: true,
                    items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (val) => setDialogState(() => selectedCat = val!),
                    decoration: const InputDecoration(labelText: "קטגוריה"),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("ביטול")),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                if (isEditing) {
                  // Update existing item
                  item.name = name;
                  item.category = selectedCat;
                  item.amount = amount;
                  item.unit = selectedUnit;
                  _saveToCloud(item);
                } else {
                  // Add new item
                  String? newKey = _dbRef.push().key;
                  if (newKey != null) {
                    final newItem = ShoppingItem(
                        id: newKey,
                        name: name,
                        category: selectedCat,
                        amount: amount,
                        unit: selectedUnit);
                    _dbRef.child(newKey).set(newItem.toJson());
                  }
                }
                Navigator.pop(context);
              }
            },
            child: Text(isEditing ? "שמור שינויים" : "הוספה"),
          ),
        ],
      ),
    );
  }
}

// --- Shopping List Widget ---
class ShoppingList extends StatelessWidget {
  final List<ShoppingItem> items;
  final Function(ShoppingItem) onSave;

  const ShoppingList({super.key, required this.items, required this.onSave});

 @override
  Widget build(BuildContext context) {
    final active = items.where((i) => i.isInList).toList();
    if (active.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
             "הרשימה ריקה. הוסיפו מוצרים מהקטלוג דרך לשונית ה-'קטלוג'!",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        );
    }

    final remaining = active.where((i) => !i.isDone && !i.isMissing).toList();
    final missing = active.where((i) => i.isMissing).toList();
    final done = active.where((i) => i.isDone).toList();

    final groupedItems = <String, List<ShoppingItem>>{};
    for (var item in remaining) {
      (groupedItems[item.category] ??= []).add(item);
    }
    final sortedCategories = categories.where((c) => groupedItems.containsKey(c)).toList();

    return ListView(
      padding: const EdgeInsets.all(8.0),
      children: [
        ...sortedCategories.map((cat) {
          return _buildSection(context, cat, groupedItems[cat]!, Colors.teal.shade700);
        }),
        if (missing.isNotEmpty) _buildSection(context, "חסר בסופר", missing, Colors.red.shade700),
        if (done.isNotEmpty) ...[
          const Divider(height: 32),
          _buildSection(context, "נאסף לעגלה", done, Colors.grey.shade600, isDoneSection: true),
        ]
      ],
    );
  }

  Widget _buildSection(BuildContext context, String title, List<ShoppingItem> items, Color color, {bool isDoneSection = false}) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
          child: Text(title, style: textTheme.headlineSmall?.copyWith(color: color)),
        ),
        ...items.map((item) => Card(
              elevation: 2,
              margin: const EdgeInsets.symmetric(vertical: 4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: Checkbox(
                  value: item.isDone,
                  activeColor: Colors.teal,
                  onChanged: (val) {
                    item.isDone = val!;
                    if (val) item.isMissing = false;
                    onSave(item);
                  },
                ),
                title: Text(item.name, style: textTheme.bodyLarge?.copyWith(decoration: item.isDone ? TextDecoration.lineThrough : null)),
                subtitle: Text("${item.amount} ${item.unit}", style: textTheme.bodyMedium),
                trailing: isDoneSection
                    ? null
                    : IconButton(
                        icon: Icon(item.isMissing ? Icons.refresh : Icons.warning_amber_rounded, color: item.isMissing ? Colors.blueAccent : Colors.amber.shade700),
                        onPressed: () {
                          item.isMissing = !item.isMissing;
                          if (item.isMissing) item.isDone = false;
                          onSave(item);
                        },
                        tooltip: item.isMissing ? 'החזר לרשימה' : 'סמן כחסר',
                      ),
              ),
            )),
        const SizedBox(height: 16),
      ],
    );
  }
}

// --- Catalog List Widget ---
class CatalogList extends StatelessWidget {
  final List<ShoppingItem> items;
  final Function(ShoppingItem) onSave;
  final Function(ShoppingItem) onEdit;
  final Function(ShoppingItem) onDelete;

  const CatalogList({super.key, required this.items, required this.onSave, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final groupedItems = <String, List<ShoppingItem>>{};
    for (var item in items) {
      (groupedItems[item.category] ??= []).add(item);
    }
    final sortedCategories = categories.where((c) => groupedItems.containsKey(c)).toList();

    return ListView(
      padding: const EdgeInsets.all(8.0),
      children: sortedCategories.map((cat) {
        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ExpansionTile(
            title: Text(cat, style: textTheme.titleLarge?.copyWith(color: Colors.teal.shade800)),
            children: (groupedItems[cat] ?? []).map((item) {
              return ListTile(
                  leading: Checkbox(
                    value: item.isInList,
                    onChanged: (val) {
                      item.isInList = val!;
                      if (!val) {
                        item.isDone = false;
                        item.isMissing = false;
                      }
                      onSave(item);
                    },
                  ),
                  title: Text(item.name),
                  subtitle: Text("${item.amount} ${item.unit}"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueGrey),
                        onPressed: () => onEdit(item),
                        tooltip: 'ערוך מוצר',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () => onDelete(item),
                        tooltip: 'מחק מוצר',
                      ),
                    ],
                  ));
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
