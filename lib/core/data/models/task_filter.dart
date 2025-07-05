class FilterState {
  final String searchQuery;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<String> selectedTags;

  const FilterState({
    this.searchQuery = '',
    this.startDate,
    this.endDate,
    this.selectedTags = const [],
  });

  FilterState copyWith({
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? selectedTags,
    bool clearStartDate = false,
    bool clearEndDate = false,
  }) {
    return FilterState(
      searchQuery: searchQuery ?? this.searchQuery,
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      selectedTags: selectedTags ?? this.selectedTags,
    );
  }
}
