import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:task_app/core/theme/app_pallete.dart';

import 'package:task_app/core/data/models/task_filter.dart';

class TagField extends StatefulWidget {
  final FilterState currentFilters;
  final List<String> allTags;
  final ThemeData theme;
  final Function(String) onTagSelected;
  final Function(String) onTagRemoved;
  final VoidCallback onCloseAllFields;
  const TagField({
    super.key,
    required this.currentFilters,
    required this.allTags,
    required this.theme,
    required this.onTagSelected,
    required this.onTagRemoved,
    required this.onCloseAllFields,
  });

  @override
  State<TagField> createState() => _TagFieldState();
}

class _TagFieldState extends State<TagField> {
  @override
  Widget build(BuildContext context) {
    final selectedTags = widget.currentFilters.selectedTags;
    final unselectedTags =
        widget.allTags.where((tag) => !selectedTags.contains(tag)).toList();
    final orderedTags = [...selectedTags, ...unselectedTags];
    return SizedBox(
      child: DropdownButtonFormField2<String>(
        key: ValueKey(widget.currentFilters.selectedTags.length),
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
                          value: (widget.currentFilters.selectedTags.contains(
                            tag,
                          )),
                          onChanged: (value) {
                            widget.onTagSelected(tag);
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
            onTap: widget.onCloseAllFields,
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
              final tags = widget.currentFilters.selectedTags;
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
                            onTap: () => widget.onTagRemoved(tag),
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
}
