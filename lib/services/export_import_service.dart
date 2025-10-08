import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:todoof/models/todo.dart';

class ExportImportService {
  static const String _fileExtension = 'json';
  static const String _fileNamePrefix = 'todos_backup';

  /// Export todos to a JSON file and return the file path
  static Future<String> exportTodos(List<Todo> todos) async {
    try {
      // Request storage permission if needed (only for Android when using external storage)
      // Note: We're using app documents directory, so no permission needed

      // Convert todos to JSON
      final todosJson = todos
          .map(
            (todo) => {
              'id': todo.id,
              'title': todo.title,
              'description': todo.description,
              'isCompleted': todo.isCompleted,
              'createdAt': todo.createdAt.toIso8601String(),
            },
          )
          .toList();

      final exportData = {
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'todos': todosJson,
      };

      final jsonString = jsonEncode(exportData);

      // Get appropriate directory based on platform
      Directory directory;
      if (Platform.isAndroid) {
        // Use application documents directory for Android (more reliable)
        directory = await getApplicationDocumentsDirectory();
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      } else {
        // Desktop platforms
        directory =
            await getDownloadsDirectory() ??
            await getApplicationDocumentsDirectory();
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${_fileNamePrefix}_$timestamp.$_fileExtension';
      final filePath = '${directory.path}/$fileName';

      // Write to file
      final file = File(filePath);
      await file.writeAsString(jsonString);

      return filePath;
    } catch (e) {
      throw Exception('Failed to export todos: $e');
    }
  }

  /// Share an exported file
  static Future<void> shareExportedFile(String filePath) async {
    try {
      await Share.shareXFiles(
        [XFile(filePath)],
        text: 'Todo App Backup',
        subject: 'My Todos Backup',
      );
    } catch (e) {
      throw Exception('Failed to share file: $e');
    }
  }

  /// Import todos from a JSON file
  static Future<List<Todo>> importTodos() async {
    try {
      // Request storage permission if needed (for file picker access)
      // File picker handles permissions internally

      // Pick a file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [_fileExtension],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        throw Exception('No file selected');
      }

      final file = File(result.files.first.path!);
      final jsonString = await file.readAsString();
      final jsonData = jsonDecode(jsonString) as Map<String, dynamic>;

      // Validate the file format
      if (!jsonData.containsKey('todos')) {
        throw Exception('Invalid file format');
      }

      final todosJson = jsonData['todos'] as List<dynamic>;
      final todos = todosJson.map((todoJson) {
        final todo = todoJson as Map<String, dynamic>;
        return Todo(
          id: todo['id'] as String,
          title: todo['title'] as String,
          description: todo['description'] as String,
          isCompleted: todo['isCompleted'] as bool,
          createdAt: DateTime.parse(todo['createdAt'] as String),
        );
      }).toList();

      return todos;
    } catch (e) {
      throw Exception('Failed to import todos: $e');
    }
  }
}
