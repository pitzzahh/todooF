import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quick_actions/quick_actions.dart';
import 'package:provider/provider.dart';
import 'providers/todo_provider.dart';
import 'package:todoof/models/todo.dart';
import 'package:todoof/services/export_import_service.dart';
import 'package:todoof/widgets/todo_list_view.dart';
import 'package:todoof/widgets/theme_toggle_button.dart';
import 'package:todoof/widgets/stats_header.dart';
import 'package:todoof/widgets/todo_dialog.dart';

// Global key for navigation from quick actions
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.system;
  QuickActions? quickActions;
  String _shortcutAction = '';

  @override
  void initState() {
    super.initState();
    // Only initialize quick actions on mobile platforms
    if (Platform.isAndroid || Platform.isIOS) {
      quickActions = const QuickActions();
      _setupQuickActions();
    }
  }

  void _setupQuickActions() {
    quickActions?.initialize((String shortcutType) {
      setState(() {
        _shortcutAction = shortcutType;
      });
    });

    quickActions?.setShortcutItems(<ShortcutItem>[
      const ShortcutItem(type: 'add_todo', localizedTitle: 'Add Todo'),
    ]);
  }

  void _toggleTheme() {
    setState(() {
      // Cycle through: system -> light -> dark -> system
      if (_themeMode == ThemeMode.system) {
        _themeMode = ThemeMode.light;
      } else if (_themeMode == ThemeMode.light) {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.system;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TodoProvider(),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'Todo App',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6366F1),
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.jetBrainsMonoTextTheme(),
          cardTheme: CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6366F1),
            brightness: Brightness.dark,
          ),
          textTheme: GoogleFonts.jetBrainsMonoTextTheme(
            ThemeData.dark().textTheme,
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        themeMode: _themeMode,
        home: TodoHomePage(
          onToggleTheme: _toggleTheme,
          themeMode: _themeMode,
          shortcutAction: _shortcutAction,
        ),
      ),
    );
  }
}

class TodoHomePage extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode themeMode;
  final String shortcutAction;

  const TodoHomePage({
    super.key,
    required this.onToggleTheme,
    required this.themeMode,
    required this.shortcutAction,
  });

  @override
  State<TodoHomePage> createState() => _TodoHomePageState();
}

class _TodoHomePageState extends State<TodoHomePage> {
  @override
  void initState() {
    super.initState();

    // Check if app was opened with a quick action
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.shortcutAction == 'add_todo') {
        _showAddTodoDialog();
      }
    });
  }

  @override
  void didUpdateWidget(TodoHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Handle quick action when the widget is updated
    if (widget.shortcutAction != oldWidget.shortcutAction &&
        widget.shortcutAction == 'add_todo') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showAddTodoDialog();
      });
    }
  }

  void _showStyledSnackBar(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color backgroundColor,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _exportTodos() async {
    final todoProvider = context.read<TodoProvider>();

    if (todoProvider.todos.isEmpty) {
      if (mounted) {
        _showStyledSnackBar(
          context,
          message: 'No todos to export',
          icon: Icons.info_outline,
          backgroundColor: Colors.orange,
        );
      }
      return;
    }

    try {
      final filePath = await ExportImportService.exportTodos(
        todoProvider.todos,
      );
      if (mounted) {
        _showExportSuccessDialog(filePath);
      }
    } catch (e) {
      if (mounted) {
        _showStyledSnackBar(
          context,
          message: 'Export failed: ${e.toString()}',
          icon: Icons.error_outline,
          backgroundColor: Colors.red.shade700,
        );
      }
    }
  }

  void _showExportSuccessDialog(String filePath) {
    final fileName = filePath.split('/').last;
    final colorScheme = Theme.of(context).colorScheme;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Export Success',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const SizedBox.shrink();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: FadeTransition(
            opacity: animation,
            child: AlertDialog.adaptive(
              icon: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_circle,
                        size: 48,
                        color: Colors.green.shade600,
                      ),
                    ),
                  );
                },
              ),
              title: const Text('Export Successful!'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Your todos have been exported to:',
                    style: TextStyle(
                      color: colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.description,
                          size: 20,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            fileName,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (Platform.isAndroid) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Find it in Files > Internal storage > Android > data > dev.araopeterj.todoof > files',
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _shareExportedFile(filePath);
                  },
                  icon: Icon(Icons.adaptive.share),
                  label: const Text('Share'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _shareExportedFile(String filePath) async {
    try {
      await ExportImportService.shareExportedFile(filePath);
    } catch (e) {
      if (mounted) {
        _showStyledSnackBar(
          context,
          message: 'Share failed: ${e.toString()}',
          icon: Icons.error_outline,
          backgroundColor: Colors.red.shade700,
        );
      }
    }
  }

  Future<void> _importTodos() async {
    try {
      final importedTodos = await ExportImportService.importTodos();
      if (!mounted) return;

      final todoProvider = context.read<TodoProvider>();

      // Add imported todos to database and list
      final todosToAdd = <Todo>[];
      for (final todo in importedTodos) {
        // Generate new ID to avoid conflicts
        final newTodo = Todo(
          id: '${DateTime.now().millisecondsSinceEpoch}_${todo.id}',
          title: todo.title,
          description: todo.description,
          isCompleted: todo.isCompleted,
          createdAt: todo.createdAt,
        );
        todosToAdd.add(newTodo);
      }

      await todoProvider.addMultipleTodos(todosToAdd);

      if (mounted) {
        _showImportSuccessDialog(importedTodos.length);
      }
    } catch (e) {
      if (mounted) {
        _showStyledSnackBar(
          context,
          message: 'Import failed: ${e.toString()}',
          icon: Icons.error_outline,
          backgroundColor: Colors.red.shade700,
        );
      }
    }
  }

  void _showImportSuccessDialog(int count) {
    final colorScheme = Theme.of(context).colorScheme;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Import Success',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const SizedBox.shrink();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: FadeTransition(
            opacity: animation,
            child: AlertDialog.adaptive(
              icon: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.cloud_download,
                        size: 48,
                        color: Colors.green.shade600,
                      ),
                    ),
                  );
                },
              ),
              title: const Text('Import Successful!'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    builder: (context, value, child) {
                      return Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - value)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TweenAnimationBuilder<int>(
                                  tween: IntTween(begin: 0, end: count),
                                  duration: const Duration(milliseconds: 800),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) {
                                    return Text(
                                      '$value',
                                      style: TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.primary,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  count == 1 ? 'todo' : 'todos',
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'have been imported successfully!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it!'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddTodoDialog() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 600; // Tablet and desktop

    if (isLargeScreen) {
      // Show dialog on large screens
      showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Add Todo',
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) {
          return const SizedBox.shrink();
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
            ),
            child: FadeTransition(
              opacity: animation,
              child: const AddTodoDialog(),
            ),
          );
        },
      );
    } else {
      // Show sheet from top on mobile
      showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Add Todo',
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) {
          return SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  margin: const EdgeInsets.all(16),
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drag handle
                      Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Add New Todo',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.headlineSmall,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => Navigator.pop(context),
                                    icon: const Icon(Icons.close),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Theme.of(
                                        context,
                                      ).colorScheme.surfaceContainerHighest,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              AddTodoForm(
                                onAdd: (title, description) {
                                  final newTodo = Todo(
                                    id: DateTime.now().millisecondsSinceEpoch
                                        .toString(),
                                    title: title,
                                    description: description,
                                    isCompleted: false,
                                    createdAt: DateTime.now(),
                                  );
                                  context.read<TodoProvider>().addTodo(newTodo);
                                  Navigator.pop(context);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(0, -1),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primaryContainer.withValues(alpha: 0.3),
              colorScheme.secondaryContainer.withValues(alpha: 0.3),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(child: StatsHeader()),
                    ThemeToggleButton(
                      onPressed: widget.onToggleTheme,
                      themeMode: widget.themeMode,
                    ),
                    _buildMoreMenu(),
                  ],
                ),
              ),
              Expanded(child: TodoListView(onAddPressed: _showAddTodoDialog)),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTodoDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Task'),
        elevation: 4,
      ),
    );
  }

  Widget _buildMoreMenu() {
    return PopupMenuButton<String>(
      onSelected: (value) {
        switch (value) {
          case 'export':
            _exportTodos();
            break;
          case 'import':
            _importTodos();
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'export',
          child: Row(
            children: [
              Icon(Icons.adaptive.share),
              const SizedBox(width: 8),
              const Text('Export Todos'),
            ],
          ),
        ),
        const PopupMenuItem<String>(
          value: 'import',
          child: Row(
            children: [
              Icon(Icons.upload),
              SizedBox(width: 8),
              Text('Import Todos'),
            ],
          ),
        ),
      ],
      icon: Icon(Icons.adaptive.more),
      tooltip: 'More options',
    );
  }
}
