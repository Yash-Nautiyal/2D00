import 'package:supabase_flutter/supabase_flutter.dart' show User;

/// "TA" from the display name, else the email's first letter, else "U".
String userInitials(User? user) {
  final name = (user?.userMetadata?['display_name'] ?? '').toString().trim();
  if (name.isNotEmpty) {
    final parts = name.split(RegExp(r'\s+'));
    return (parts.length > 1
            ? '${parts.first[0]}${parts.last[0]}'
            : parts.first[0])
        .toUpperCase();
  }
  final email = (user?.email ?? '').trim();
  return email.isNotEmpty ? email[0].toUpperCase() : 'U';
}

/// The display name, else the part of the email before "@", else "You".
String userName(User? user) {
  final name = (user?.userMetadata?['display_name'] ?? '').toString().trim();
  if (name.isNotEmpty) return name;
  final email = (user?.email ?? '').trim();
  return email.contains('@') ? email.split('@').first : 'You';
}
