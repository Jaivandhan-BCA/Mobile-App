import 'package:equatable/equatable.dart';

/// Lightweight care recipient summary used by the global shell selector.
class CareRecipientSummary extends Equatable {
  const CareRecipientSummary({
    required this.id,
    required this.fullName,
    required this.relationship,
    this.careNotes,
  });

  final String id;
  final String fullName;
  final String relationship;
  final String? careNotes;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  List<Object?> get props => [id, fullName, relationship, careNotes];
}
