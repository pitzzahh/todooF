import 'package:flutter/foundation.dart';
import 'package:todoof/models/todo.dart';
import 'package:todoof/database/database_helper.dart';

class TodoProvider extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Todo> _todos = [];
  bool _isLoading = true;

  List<Todo> get todos => List.unmodifiable(_todos);
  bool get isLoading => _isLoading;

  int get pendingCount => _todos.where((t) => !t.isCompleted).length;
  int get completedCount => _todos.where((t) => t.isCompleted).length;

  TodoProvider() {
    loadTodos();
  }

  Future<void> loadTodos() async {
    _isLoading = true;
    notifyListeners();

    try {
      _todos = await _dbHelper.getAllTodos();
    } catch (e) {
      debugPrint('Error loading todos: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addTodo(Todo todo) async {
    try {
      await _dbHelper.insertTodo(todo);
      _todos.insert(0, todo);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding todo: $e');
      return false;
    }
  }

  Future<bool> updateTodo(Todo updatedTodo) async {
    try {
      await _dbHelper.updateTodo(updatedTodo);
      final index = _todos.indexWhere((t) => t.id == updatedTodo.id);
      if (index != -1) {
        _todos[index] = updatedTodo;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Error updating todo: $e');
      return false;
    }
  }

  Future<bool> toggleTodo(String todoId) async {
    try {
      final index = _todos.indexWhere((t) => t.id == todoId);
      if (index == -1) return false;

      final updatedTodo = _todos[index].copyWith(
        isCompleted: !_todos[index].isCompleted,
      );

      await _dbHelper.updateTodo(updatedTodo);
      _todos[index] = updatedTodo;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error toggling todo: $e');
      return false;
    }
  }

  Future<bool> deleteTodo(String todoId) async {
    try {
      await _dbHelper.deleteTodo(todoId);
      _todos.removeWhere((t) => t.id == todoId);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error deleting todo: $e');
      return false;
    }
  }

  Future<bool> addMultipleTodos(List<Todo> todos) async {
    try {
      for (final todo in todos) {
        await _dbHelper.insertTodo(todo);
        _todos.insert(0, todo);
      }
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Error adding multiple todos: $e');
      return false;
    }
  }
}
