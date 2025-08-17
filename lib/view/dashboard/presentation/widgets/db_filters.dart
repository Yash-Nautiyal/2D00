import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:task_app/core/common/components/custom_textfield.dart';
import 'package:task_app/core/data/models/task_filter.dart' show FilterState;
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/core/data/models/task_model.dart';

class DbFilters extends StatefulWidget {
  final ThemeData theme;
  final List<Task> allTasks;
  final Function(FilterState) onFiltersChanged;
  final FilterState? currentFilters;
  final bool? isGrid;
  final VoidCallback? onGridToggled;
  const DbFilters({
    super.key,
    required this.theme,
    required this.allTasks,
    required this.onFiltersChanged,
    this.currentFilters,
    this.isGrid = false,
    this.onGridToggled,
  });

  @override
  State<DbFilters> createState() => _DbFiltersState();
}

class _DbFiltersState extends State<DbFilters> with TickerProviderStateMixin {
  late AnimationController _searchController;
  late AnimationController _dateController;
  late AnimationController _tagController;
  late FilterState _currentFilters;

  bool _isSearchExpanded = false;
  bool _isDateExpanded = false;
  bool _isTagExpanded = false;

  final TextEditingController _searchTextController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final multiValueListenable = ValueNotifier<List<String>>([]);

  @override
  void initState() {
    super.initState();
    _searchController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _dateController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _tagController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _currentFilters = widget.currentFilters ?? FilterState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _dateController.dispose();
    _tagController.dispose();
    _searchTextController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<String> get _allTags {
    final allTags = <String>{};
    for (final task in widget.allTasks) {
      allTags.addAll(task.tags);
    }
    return allTags.toList()..sort();
  }

  void _closeAllFields() {
    if (_isSearchExpanded) {
      _searchController.reverse();
      _searchTextController.clear();
      _updateFilters(_currentFilters.copyWith(searchQuery: ''));
    }
    if (_isDateExpanded) {
      _dateController.reverse();
      _updateFilters(
        _currentFilters.copyWith(clearStartDate: true, clearEndDate: true),
      );
    }
    if (_isTagExpanded) {
      _tagController.reverse();
      _updateFilters(_currentFilters.copyWith(selectedTags: []));
    }

    setState(() {
      _isSearchExpanded = false;
      _isDateExpanded = false;
      _isTagExpanded = false;
    });
  }

  void _toggleSearch() {
    _closeAllFields();
    setState(() {
      _isSearchExpanded = true;
      _searchController.forward();
      _searchFocusNode.requestFocus();
    });
  }

  void _toggleDate() {
    _closeAllFields();
    setState(() {
      _isDateExpanded = true;
      _dateController.forward();
    });
  }

  void _toggleTag() {
    _closeAllFields();
    setState(() {
      _isTagExpanded = true;
      _tagController.forward();
    });
  }

  void _updateFilters(FilterState newFilters) {
    setState(() {
      _currentFilters = newFilters;
    });
    widget.onFiltersChanged(newFilters);
  }

  void _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),

      initialDateRange:
          _currentFilters.startDate != null && _currentFilters.endDate != null
              ? DateTimeRange(
                start: _currentFilters.startDate!,
                end: _currentFilters.endDate!,
              )
              : null,
    );

    if (picked != null) {
      _updateFilters(
        _currentFilters.copyWith(startDate: picked.start, endDate: picked.end),
      );
    }
  }

  void _onTagSelected(String selectedTag) {
    List<String> updatedTags = List.from(_currentFilters.selectedTags);

    if (updatedTags.contains(selectedTag)) {
      updatedTags.remove(selectedTag);
    } else {
      updatedTags.add(selectedTag);
    }

    _updateFilters(_currentFilters.copyWith(selectedTags: updatedTags));
  }

  void _removeTag(String tag) {
    List<String> updatedTags = List.from(_currentFilters.selectedTags);
    updatedTags.remove(tag);
    _updateFilters(_currentFilters.copyWith(selectedTags: updatedTags));
  }

  Widget _buildSearchField() {
    return Container(
      key: const ValueKey('search-field'),
      constraints: BoxConstraints(maxWidth: 200),
      height: 48,
      child: CustomTextfield(
        controller: _searchTextController,
        keyboardType: TextInputType.text,
        theme: widget.theme,
        onchange: (value) {
          _updateFilters(_currentFilters.copyWith(searchQuery: value));
        },
        hintText: '',
        labelText: 'Search by Title',
        close: true,
        onClose: () => _closeAllFields(),
      ),
    );
  }

  Widget _buildDateField() {
    return InkWell(
      onTap: _selectDateRange,
      child: Container(
        key: const ValueKey('date-field'),
        constraints: const BoxConstraints(
          maxWidth: 200,
          minWidth: 150,
        ), // Added minWidth
        height: 48,
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ).copyWith(right: 0),
        decoration: BoxDecoration(
          border: Border.all(color: widget.theme.dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min, // Changed from max to min
          children: [
            SvgPicture.asset(
              'assets/icons/common/solid/ic-solar-calendar-mark-bold-duotone.svg',
              color: widget.theme.disabledColor,
              width: 20,
            ),
            const SizedBox(width: 8),
            Flexible(
              // Changed from Expanded to Flexible
              child: Text(
                _currentFilters.startDate != null &&
                        _currentFilters.endDate != null
                    ? '${_currentFilters.startDate!.day}/${_currentFilters.startDate!.month} - ${_currentFilters.endDate!.day}/${_currentFilters.endDate!.month}'
                    : 'Select dates',
                style: widget.theme.textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis, // Added overflow handling
                maxLines: 1, // Ensure single line
              ),
            ),
            IconButton(
              onPressed: _closeAllFields,
              icon: const Icon(Icons.close, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagField() {
    final selectedTags = _currentFilters.selectedTags;
    final unselectedTags =
        _allTags.where((tag) => !selectedTags.contains(tag)).toList();
    final orderedTags = [...selectedTags, ...unselectedTags];

    return SizedBox(
      child: DropdownButtonFormField2<String>(
        key: ValueKey(_currentFilters.selectedTags.length),

        isExpanded: true,
        value: null,
        onChanged: (value) {},
        items:
            orderedTags
                .map(
                  (tag) => DropdownMenuItem<String>(
                    value: tag,
                    enabled: true,
                    child: StatefulBuilder(
                      builder: (context, setState) {
                        return CheckboxListTile(
                          contentPadding: EdgeInsets.only(left: 2, right: 0),
                          value: (_currentFilters.selectedTags.contains(tag)),
                          onChanged: (value) {
                            _onTagSelected(tag);
                            setState(() {});
                          },

                          title: Text(
                            tag,
                            style: widget.theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                )
                .toList(),
        decoration: InputDecoration(
          labelText: "Filter by Tags",
          labelStyle: widget.theme.textTheme.bodyMedium,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          suffixIcon: GestureDetector(
            onTap: () => _closeAllFields(),
            child: Icon(Icons.close, size: 20),
          ),
        ),

        dropdownStyleData: DropdownStyleData(
          elevation: 0,
          maxHeight: 200,
          useSafeArea: true,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              colors: [
                Theme.of(context).brightness == Brightness.dark
                    ? const Color.fromARGB(255, 84, 47, 45)
                    : const Color.fromARGB(255, 254, 237, 221),
                Theme.of(context).brightness == Brightness.dark
                    ? Color.fromARGB(255, 18, 21, 25).withAlpha(250)
                    : const Color.fromARGB(255, 251, 251, 251),
                Theme.of(context).brightness == Brightness.dark
                    ? Color.fromARGB(255, 17, 20, 26).withAlpha(250)
                    : const Color.fromARGB(255, 251, 251, 251),
                Theme.of(context).brightness == Brightness.dark
                    ? const Color.fromARGB(255, 28, 44, 49)
                    : const Color.fromARGB(255, 225, 255, 255),
              ],
              stops:
                  widget.theme.brightness == Brightness.dark
                      ? [0.0, .17, .87, .99]
                      : [0.05, 0.3, .7, 0.99],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
          ),
        ),

        customButton: Container(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Builder(
            builder: (context) {
              const maxChips = 3; // Adjust this number based on your UI/width
              final tags = _currentFilters.selectedTags;
              final chipsToShow = tags.take(maxChips).toList();
              final hiddenCount = tags.length - chipsToShow.length;

              return Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.start,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ...chipsToShow.map(
                    (tag) => Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppPallete.infoMain.withOpacity(.15),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tag,
                            style: widget.theme.textTheme.bodyMedium?.copyWith(
                              color: AppPallete.infoMain.withOpacity(.9),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => _removeTag(tag),
                            child: SvgPicture.asset(
                              'assets/icons/arrow/ic-solid-close.svg',
                              color: AppPallete.infoMain,
                              width: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (hiddenCount > 0)
                    Text(
                      "+$hiddenCount",
                      style: widget.theme.textTheme.bodySmall,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Search - Icon transforms to field
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axis: Axis.horizontal,
                  child: child,
                ),
              );
            },
            child:
                _isSearchExpanded
                    ? Container(
                      key: const ValueKey('search-field'),
                      height: 55, // <-- Increase height to fit floating label
                      alignment: Alignment.center,
                      child: _buildSearchField(),
                    )
                    : IconButton(
                      key: const ValueKey('search-icon'),
                      onPressed: _toggleSearch,
                      icon: SvgPicture.asset(
                        'assets/icons/ic-eva_search-fill.svg',
                        color: widget.theme.disabledColor,
                      ),
                    ),
          ),

          // Date - Icon transforms to field
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                // Changed from ScaleTransition to FadeTransition
                opacity: animation,
                child: SizeTransition(
                  sizeFactor: animation,
                  axis: Axis.horizontal,
                  child: child,
                ),
              );
            },
            child:
                _isDateExpanded
                    ? _buildDateField()
                    : IconButton(
                      key: const ValueKey('date-icon'),
                      onPressed: _toggleDate,
                      icon: SvgPicture.asset(
                        'assets/icons/ic-calender.svg',
                        // ignore: deprecated_member_use
                        color: widget.theme.disabledColor,
                      ),
                    ),
          ),

          // Tag - Icon transforms to field
          Flexible(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(
                  // Changed from ScaleTransition to FadeTransition
                  opacity: animation,
                  child: SizeTransition(
                    sizeFactor: animation,
                    axis: Axis.horizontal,
                    child: child,
                  ),
                );
              },
              child:
                  _isTagExpanded
                      ? Container(
                        height: 55, // <-- Increase height to fit floating label
                        alignment: Alignment.center,
                        child: _buildTagField(),
                      )
                      : IconButton(
                        key: const ValueKey('tag-icon'),
                        onPressed: _toggleTag,
                        icon: SvgPicture.asset(
                          'assets/icons/common/solid/ic-solar-tag.svg',
                          // ignore: deprecated_member_use
                          color: widget.theme.disabledColor,
                        ),
                      ),
            ),
          ),
          if (widget.onGridToggled != null && widget.isGrid != null)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(
                  // Changed from ScaleTransition to FadeTransition
                  opacity: animation,
                  child: child,
                );
              },
              child:
                  widget.isGrid!
                      ? IconButton(
                        key: const ValueKey('list-icon'),
                        onPressed: widget.onGridToggled?.call,
                        icon: SvgPicture.asset(
                          'assets/icons/common/solid/ic-solar-list.svg',
                          // ignore: deprecated_member_use
                          color: widget.theme.disabledColor,
                        ),
                      )
                      : IconButton(
                        key: const ValueKey('grid-icon'),
                        onPressed: widget.onGridToggled?.call,
                        icon: SvgPicture.asset(
                          'assets/icons/common/solid/ic-solar-widget.svg',
                          // ignore: deprecated_member_use
                          color: widget.theme.disabledColor,
                        ),
                      ),
            ),
        ],
      ),
    );
  }
}
