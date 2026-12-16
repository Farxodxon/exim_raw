enum PermitStatus { expired, soon, active, unknown }

/// Returns permit status relative to [today].
///
/// A permit expiring today is still active, so it is reported as [soon].
PermitStatus permitStatus(String? validUntil, DateTime today) {
  final raw = validUntil?.trim();
  if (raw == null || raw.isEmpty) return PermitStatus.unknown;

  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return PermitStatus.unknown;

  final date = DateTime.utc(parsed.year, parsed.month, parsed.day);
  final base = DateTime.utc(today.year, today.month, today.day);
  final days = date.difference(base).inDays;

  if (days < 0) return PermitStatus.expired;
  if (days <= 30) return PermitStatus.soon;
  return PermitStatus.active;
}
