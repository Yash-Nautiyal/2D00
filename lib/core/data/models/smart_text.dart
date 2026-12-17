/// What the add/edit title field understood: the title without the date and
/// #tag words, the due time it named (if any) and its tags.
class SmartText {
  final String title;
  final DateTime? due;
  final List<String> tags;

  const SmartText({required this.title, this.due, this.tags = const []});
}
