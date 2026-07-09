import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'https://hyglczubqpebqrhswxmp.supabase.co';
const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imh5Z2xjenVicXBlYnFyaHN3eG1wIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODM1MDI3MjMsImV4cCI6MjA5OTA3ODcyM30.mZLGgILYu7avRVHLlnY8TAvBK9H5C-33TsdEPe52keU';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const MyApp());
}

final supabase = Supabase.instance.client;

const Color primaryColor = Color(0xFF4F46E5); // Indigo
const Color backgroundColor = Color(0xFFF5F7FA);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'To-Do',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: backgroundColor,
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> tasks = [];
  bool isLoading = true;

  // NEW: controls whether the search box is showing in the app bar
  bool isSearching = false;
  final TextEditingController searchController = TextEditingController();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchTasks();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    searchController.dispose();
    super.dispose();
  }

  // Fetches ALL tasks (used when there's no search text)
  Future<void> fetchTasks() async {
    setState(() => isLoading = true);
    try {
      final response = await supabase
          .from('task')
          .select()
          .order('created_at', ascending: false);
      setState(() {
        tasks = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (error) {
      setState(() => isLoading = false);
      _showMessage('Error loading tasks: $error');
    }
  }

  // NEW: Fetches only tasks whose title matches what was typed.
  // This is the "database-oriented" search — Supabase does the filtering,
  // not our Flutter code.
  Future<void> searchTasks(String query) async {
    setState(() => isLoading = true);
    try {
      final response = await supabase
          .from('task')
          .select()
          .ilike('title', '%$query%')
          .order('created_at', ascending: false);
      setState(() {
        tasks = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (error) {
      setState(() => isLoading = false);
      _showMessage('Error searching tasks: $error');
    }
  }

  Future<void> addTask(String title, String description) async {
    try {
      await supabase.from('task').insert({
        'title': title,
        'description': description,
      });
      _showMessage('Task added successfully!');
      fetchTasks();
    } catch (error) {
      _showMessage('Error adding task: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // NEW: turns the search box on/off
  void _toggleSearch() {
    setState(() {
      isSearching = !isSearching;
      if (!isSearching) {
        searchController.clear();
        fetchTasks(); // back to showing everything
      }
    });
  }

  void _openDetailsBottomSheet() {
    titleController.clear();
    descriptionController.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Details',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                  onPressed: () {
                    final title = titleController.text.trim();
                    final description = descriptionController.text.trim();
                    if (title.isEmpty) {
                      _showMessage('Please enter a title');
                      return;
                    }
                    addTask(title, description);
                    Navigator.pop(context);
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Save', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: primaryColor,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        drawer: Drawer(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 60, bottom: 25),
                decoration: const BoxDecoration(color: primaryColor),
                child: const Column(
                  children: [
                    CircleAvatar(
                      radius: 35,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.check_circle, color: primaryColor, size: 40),
                    ),
                    SizedBox(height: 12),
                    Text(
                      "To-Do App",
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const ListTile(leading: Icon(Icons.home_rounded), title: Text("Home")),
              const ListTile(leading: Icon(Icons.task_alt), title: Text("Tasks")),
              const ListTile(leading: Icon(Icons.settings), title: Text("Settings")),
              const Divider(),
              const ListTile(leading: Icon(Icons.info_outline), title: Text("About")),
            ],
          ),
        ),
        appBar: AppBar(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          // NEW: shows either the normal title OR a search TextField
          title: isSearching
              ? TextField(
                  controller: searchController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                  decoration: const InputDecoration(
                    hintText: 'Search tasks...',
                    hintStyle: TextStyle(color: Colors.white70),
                    border: InputBorder.none,
                  ),
                  onChanged: (value) {
                    if (value.trim().isEmpty) {
                      fetchTasks();
                    } else {
                      searchTasks(value.trim());
                    }
                  },
                )
              : const Text(
                  "To-Do",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
          // NEW: the search icon, top-right corner of the app bar
          actions: [
            IconButton(
              icon: Icon(isSearching ? Icons.close : Icons.search),
              onPressed: _toggleSearch,
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: fetchTasks,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isSearching) ...[
                  const Text(
                    "Today's Tasks",
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Stay organized and complete your goals.",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                  ),
                  const SizedBox(height: 30),
                ],
                Expanded(
                  child: isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : tasks.isEmpty
                          ? Center(
                              child: Card(
                                elevation: 3,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(40),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.assignment_outlined, size: 80, color: Colors.grey),
                                      const SizedBox(height: 20),
                                      Text(
                                        isSearching ? "No Matches Found" : "No Tasks Yet",
                                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        isSearching
                                            ? "Try a different search term."
                                            : "Tap the + button to add your first task.",
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: Colors.grey, fontSize: 16),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              itemCount: tasks.length,
                              itemBuilder: (context, index) {
                                final task = tasks[index];
                                return Card(
                                  elevation: 2,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: ListTile(
                                    leading: const Icon(Icons.check_circle_outline, color: primaryColor),
                                    title: Text(
                                      task['title'] ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(task['description'] ?? ''),
                                  ),
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 6,
          icon: const Icon(Icons.add),
          label: const Text("Add Task"),
          onPressed: _openDetailsBottomSheet,
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      ),
    );
  }
}