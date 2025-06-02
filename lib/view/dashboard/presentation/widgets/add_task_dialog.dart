import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/common/components/custom_textbutton.dart';
import 'package:task_app/core/common/components/custom_textfield.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:textfield_tags/textfield_tags.dart';

class AddTaskDialog extends StatefulWidget {
  final Function(Task) onTaskCreated;
  final ThemeData theme;
  const AddTaskDialog({
    super.key,
    required this.onTaskCreated,
    required this.theme,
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
      _printSubtaskTitles();
    });
  }

  void _printSubtaskTitles() {
    for (final controller in _subtaskControllers) {
      print(controller.text);
    }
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
                  Text('Create New Task', style: theme.textTheme.titleMedium),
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
                                      color: _getPriorityColor(priority),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _getPriorityText(priority),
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
                                _getStatusText(status),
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

                    // Add Subtasks Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Transform.scale(
                          scale: .65,
                          child: Switch(
                            value: _addSubtasks,
                            activeTrackColor: theme.colorScheme.primary,
                            onChanged: (value) {
                              setState(() {
                                _subtaskControllers.add(
                                  TextEditingController(),
                                );
                                _addSubtasks = value;
                              });
                            },
                          ),
                        ),
                        Text('Add Subtasks', style: theme.textTheme.bodyMedium),
                      ],
                    ),

                    // Subtasks Section
                    if (_addSubtasks) ...[
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: theme.dividerColor.withAlpha(10),
                          ),
                        ),
                        color: theme.scaffoldBackgroundColor,
                        child: Padding(
                          padding: const EdgeInsets.all(10.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Subtasks",
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.tertiary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._subtaskControllers.asMap().entries.map((
                                entry,
                              ) {
                                final idx = entry.key;
                                final controller = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: CustomTextfield(
                                    controller: controller,
                                    keyboardType: TextInputType.text,
                                    theme: theme,
                                    onchange: (value) {
                                      setState(() {
                                        controller.text = value;
                                      });
                                    },
                                    hintText: 'Enter subtask',
                                    labelText: 'Subtask',
                                    close: true,
                                    onClose: () {
                                      setState(() {
                                        _subtaskControllers.removeAt(idx);
                                      });
                                    },
                                  ),
                                );
                              }),
                              GestureDetector(
                                onTap: _addSubtaskField,
                                child: Row(
                                  children: [
                                    Text(
                                      "+",
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            color: theme.colorScheme.tertiary,
                                            fontSize: 20,
                                          ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Add Subtasks",
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            color: theme.colorScheme.tertiary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Tags
                    TextFieldTags<String>(
                      textfieldTagsController: _stringTagController,
                      textSeparators: const [' ', ','],
                      inputFieldBuilder: (context, inputFieldValues) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          child: TextField(
                            onTap: () {
                              _stringTagController.getFocusNode?.requestFocus();
                            },
                            controller: inputFieldValues.textEditingController,
                            focusNode: inputFieldValues.focusNode,
                            decoration: InputDecoration(
                              isDense: true,
                              border: const OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Color.fromARGB(255, 74, 137, 92),
                                  width: 3.0,
                                ),
                              ),
                              focusedBorder: const OutlineInputBorder(
                                borderSide: BorderSide(
                                  color: Color.fromARGB(255, 74, 137, 92),
                                  width: 3.0,
                                ),
                              ),
                              helperText: 'Enter language...',
                              helperStyle: const TextStyle(
                                color: Color.fromARGB(255, 74, 137, 92),
                              ),
                              hintText:
                                  inputFieldValues.tags.isNotEmpty
                                      ? ''
                                      : "Enter tag...",
                              errorText: inputFieldValues.error,

                              prefixIcon:
                                  inputFieldValues.tags.isNotEmpty
                                      ? SingleChildScrollView(
                                        controller:
                                            inputFieldValues
                                                .tagScrollController,
                                        scrollDirection: Axis.vertical,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            top: 8,
                                            bottom: 8,
                                            left: 8,
                                          ),
                                          child: Wrap(
                                            runSpacing: 4.0,
                                            spacing: 4.0,
                                            children:
                                                inputFieldValues.tags.map((
                                                  String tag,
                                                ) {
                                                  return Container(
                                                    decoration:
                                                        const BoxDecoration(
                                                          borderRadius:
                                                              BorderRadius.all(
                                                                Radius.circular(
                                                                  20.0,
                                                                ),
                                                              ),
                                                          color: Color.fromARGB(
                                                            255,
                                                            74,
                                                            137,
                                                            92,
                                                          ),
                                                        ),
                                                    margin:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 5.0,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10.0,
                                                          vertical: 5.0,
                                                        ),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        InkWell(
                                                          child: Text(
                                                            '#$tag',
                                                            style:
                                                                const TextStyle(
                                                                  color:
                                                                      Colors
                                                                          .white,
                                                                ),
                                                          ),
                                                          onTap: () {
                                                            //print("$tag selected");
                                                          },
                                                        ),
                                                        const SizedBox(
                                                          width: 4.0,
                                                        ),
                                                        InkWell(
                                                          child: const Icon(
                                                            Icons.cancel,
                                                            size: 14.0,
                                                            color:
                                                                Color.fromARGB(
                                                                  255,
                                                                  233,
                                                                  233,
                                                                  233,
                                                                ),
                                                          ),
                                                          onTap: () {
                                                            inputFieldValues
                                                                .onTagRemoved(
                                                                  tag,
                                                                );
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                  );
                                                }).toList(),
                                          ),
                                        ),
                                      )
                                      : null,
                            ),
                            onChanged: inputFieldValues.onTagChanged,
                            onSubmitted: inputFieldValues.onTagSubmitted,
                          ),
                        );
                      },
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
              child: Row(
                children: [
                  const Spacer(),
                  CustomTextButton(
                    child: Text(
                      "Cancel",
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onClick: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  CustomTextButton(
                    backgroundColor: theme.colorScheme.tertiary,
                    onClick: _createTask,
                    child: Text(
                      "Create Task",
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.scaffoldBackgroundColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return Colors.green;
      case TaskPriority.medium:
        return Colors.orange;
      case TaskPriority.high:
        return Colors.red;
    }
  }

  String _getPriorityText(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
    }
  }

  String _getStatusText(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return 'To Do';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.completed:
        return 'Completed';
      case TaskStatus.overdue:
        return 'Overdue';
    }
  }
}
