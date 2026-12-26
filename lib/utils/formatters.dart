/// `₹348`, or `₹348.50` when there are paise.
String formatRupees(double amount) {
  final text = amount.toStringAsFixed(2);
  return '₹${text.endsWith('.00') ? text.substring(0, text.length - 3) : text}';
}

/// Formats a local date as `5 Mar 2026, 4:07 PM`.
String formatDateTime(DateTime value) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final d = value.toLocal();
  final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final minute = d.minute.toString().padLeft(2, '0');
  final period = d.hour < 12 ? 'AM' : 'PM';
  return '${d.day} ${months[d.month - 1]} ${d.year}, $hour:$minute $period';
}

String greetingFor(DateTime now) {
  if (now.hour >= 5 && now.hour < 12) return 'Good morning';
  if (now.hour >= 12 && now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}

/// Last six characters of a Firestore id, enough for support conversations.
String shortId(String id) =>
    (id.length <= 6 ? id : id.substring(id.length - 6)).toUpperCase();
