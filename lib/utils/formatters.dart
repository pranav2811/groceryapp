/// `₹348`, or `₹348.50` when there are paise.
String formatRupees(double amount) {
  final text = amount.toStringAsFixed(2);
  return '₹${text.endsWith('.00') ? text.substring(0, text.length - 3) : text}';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Formats a local date as `5 Mar 2026`.
String formatDate(DateTime value) {
  final d = value.toLocal();
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

/// Formats a local date and time as `5 Mar 2026, 4:07 PM`.
String formatDateTime(DateTime value) {
  final d = value.toLocal();
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  return '${formatDate(d)}, $hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// `5 min ago` for today's orders, and the date for older ones.
String timeAgo(DateTime value, DateTime now) {
  final age = now.difference(value);
  if (age.inMinutes < 1) return 'Just now';
  if (age.inHours < 1) return '${age.inMinutes} min ago';
  if (age.inHours < 24) return '${age.inHours} h ago';
  return formatDate(value);
}

String greetingFor(DateTime now) {
  if (now.hour >= 5 && now.hour < 12) return 'Good morning';
  if (now.hour >= 12 && now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}

/// Last six characters of a Firestore id, enough for support conversations.
String shortId(String id) =>
    (id.length <= 6 ? id : id.substring(id.length - 6)).toUpperCase();
