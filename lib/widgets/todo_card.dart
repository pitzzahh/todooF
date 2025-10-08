import 'package:flutter/material.dart';
import 'package:todoof/models/todo.dart';
import 'package:intl/intl.dart';

class TodoCard extends StatelessWidget {
  final Todo todo;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const TodoCard({
    super.key,
    required this.todo,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: todo.isCompleted
            ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: todo.isCompleted
            ? []
            : [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _CheckboxIndicator(isCompleted: todo.isCompleted),
                const SizedBox(width: 16),
                Expanded(child: _TodoContent(todo: todo)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckboxIndicator extends StatelessWidget {
  final bool isCompleted;

  const _CheckboxIndicator({required this.isCompleted});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isCompleted ? colorScheme.primary : colorScheme.outline,
          width: 2,
        ),
        color: isCompleted ? colorScheme.primary : Colors.transparent,
      ),
      child: isCompleted
          ? Icon(Icons.check, size: 16, color: colorScheme.onPrimary)
          : null,
    );
  }
}

class _TodoContent extends StatelessWidget {
  final Todo todo;

  const _TodoContent({required this.todo});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 300),
          style: Theme.of(context).textTheme.titleMedium!.copyWith(
            decoration: todo.isCompleted
                ? TextDecoration.lineThrough
                : TextDecoration.none,
            color: todo.isCompleted
                ? colorScheme.onSurface.withValues(alpha: 0.5)
                : colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
          child: Text(todo.title),
        ),
        if (todo.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: todo.isCompleted
                  ? colorScheme.onSurface.withValues(alpha: 0.3)
                  : colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            child: Text(
              todo.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          DateFormat('MMM dd, yyyy • hh:mm a').format(todo.createdAt),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ],
    );
  }
}
