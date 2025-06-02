import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/common/actions/task_actions.dart'
    show getPriorityColor, getPriorityText, getStatusText;
import 'package:task_app/core/common/components/custom_textfield.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/dialogs/footer_buttons.dart';
import 'package:task_app/view/dashboard/presentation/widgets/dialogs/tags_field.dart';
import 'package:task_app/view/dashboard/presentation/widgets/dialogs/subtasks_field.dart';
import 'package:textfield_tags/textfield_tags.dart';

class AddTaskDialog extends StatefulWidget {
  final Function(Task) onTaskCreated;
  final ThemeData theme;
  final Task? task;
  final bool isEdit;
  const AddTaskDialog({
    super.key,
    required this.onTaskCreated,
    required this.theme,
    this.task,
    this.isEdit = false,
  });

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _stringTagController = StringTagController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  TaskPriority _selectedPriority = TaskPriority.medium;
  TaskStatus _selectedStatus = TaskStatus.todo;
  bool _addSubtasks = false;

  final List<SubTask> _subtasks = [];
  final _subtaskController = TextEditingController();
  final List<TextEditingController> _subtaskControllers = [];

  @override
  void initState() {
    super.initState();
    if (widget.isEdit && widget.task != null) {
      _titleController.text = widget.task!.title;
      _descriptionController.text = widget.task!.description;
      _selectedDate = widget.task!.dueDate;
      _selectedTime = widget.task!.dueTime;
      _selectedPriority = widget.task!.priority;
      _selectedStatus = widget.task!.status;
      _subtasks.addAll(widget.task!.subtasks);
      _addSubtasks = _subtasks.isNotEmpty;
      for (var subtask in _subtasks) {
        _subtaskControllers.add(TextEditingController(text: subtask.title));
      }
      for (var tags in widget.task!.tags) {
        _stringTagController.addTag(tags);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _stringTagController.dispose();
    _subtaskController.dispose();
    for (final controller in _subtaskControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _selectDateTime() async {
    await _selectDate();
    if (_selectedDate != null) {
      await _selectTime();
    }
  }

  void _storeSubtasks() {
    _subtasks.clear();
    for (final controller in _subtaskControllers) {
      if (controller.text.trim().isNotEmpty) {
        _subtasks.add(controller.text.trim() as SubTask);
      }
    }
  }

  void _createTask() {
    _storeSubtasks();
    // Now _subtasks contains all entered subtasks
    if (_titleController.text.trim().isEmpty ||
        _selectedDate == null ||
        _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final tags = _stringTagController.getTags!.map((tag) => tag).toList();

    final task = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: _selectedDate!,
      dueTime: _selectedTime!,
      priority: _selectedPriority,
      status: _selectedStatus,
      subtasks: _subtasks,
      tags: tags,
    );

    widget.onTaskCreated(task);
    Navigator.of(context).pop();
  }

  String _formatDateTime() {
    if (_selectedDate == null && _selectedTime == null) {
      return '';
    }

    String result = '';
    if (_selectedDate != null) {
      result +=
          '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}';
    }
    if (_selectedTime != null) {
      if (result.isNotEmpty) result += ' at ';
      result += _selectedTime!.format(context);
    }
    return result;
  }

  void _addSubtaskField() {
    setState(() {
      _subtaskControllers.add(TextEditingController());
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Text(
                    widget.isEdit ? 'Update Task' : 'Create New Task',
                    style: theme.textTheme.titleMedium,
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: theme.disabledColor),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Task Title
                    CustomTextfield(
                      controller: _titleController,
                      keyboardType: TextInputType.text,
                      theme: theme,
                      onchange: (value) {
                        setState(() {
                          _titleController.text = value;
                        });
                      },
                      hintText: 'Enter task title',
                      labelText: 'Task Title *',
                    ),
                    const SizedBox(height: 16),
                    // Description
                    CustomTextfield(
                      controller: _descriptionController,
                      keyboardType: TextInputType.multiline,
                      theme: theme,
                      onchange: (value) {
                        setState(() {
                          _descriptionController.text = value;
                        });
                      },
                      hintText: 'Enter task description',
                      labelText: 'Description',
                      maxLines: 3,
                      minLines: 3,
                    ),
                    const SizedBox(height: 16),

                    // Due Date & Time
                    InkWell(
                      onTap: _selectDateTime,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.colorScheme.outline.withOpacity(0.5),
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _formatDateTime().isEmpty
                                    ? 'Due Date & Time *'
                                    : _formatDateTime(),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color:
                                      _formatDateTime().isEmpty
                                          ? theme.disabledColor
                                          : theme.colorScheme.tertiary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SvgPicture.asset(
                              "assets/icons/ic-calender.svg",
                              color: theme.disabledColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Priority
                    DropdownButtonFormField<TaskPriority>(
                      alignment: AlignmentDirectional.bottomStart,
                      value: _selectedPriority,
                      decoration: InputDecoration(
                        labelText: 'Priority *',
                        labelStyle: theme.textTheme.bodyMedium,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items:
                          TaskPriority.values.map((priority) {
                            return DropdownMenuItem(
                              value: priority,
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: getPriorityColor(priority),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    getPriorityText(priority),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedPriority = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Status
                    DropdownButtonFormField<TaskStatus>(
                      value: _selectedStatus,
                      decoration: InputDecoration(
                        labelText: 'Status *',
                        labelStyle: theme.textTheme.bodyMedium,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items:
                          TaskStatus.values.map((status) {
                            return DropdownMenuItem(
                              value: status,
                              child: Text(
                                getStatusText(status),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _selectedStatus = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Subtasks Field
                    SubtasksField(
                      theme: theme,
                      addSubtasks: _addSubtasks,
                      subtaskControllers: _subtaskControllers,
                      onSubtasksToggled: (value) {
                        setState(() {
                          _subtaskControllers.clear();
                          _addSubtasks = value;
                          if (value) {
                            _subtaskControllers.add(TextEditingController());
                          }
                        });
                      },
                      onAddSubtask: _addSubtaskField,
                      onRemoveSubtask: (idx) {
                        setState(() {
                          _subtaskControllers.removeAt(idx);
                        });
                      },
                    ),

                    const SizedBox(height: 16),

                    // Tags
                    TagsField(
                      theme: theme,
                      stringTagController: _stringTagController,
                    ),
                  ],
                ),
              ),
            ),

            // Action Buttons
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: FooterButtons(
                theme: theme,
                createTask: _createTask,
                isEdit: widget.isEdit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
