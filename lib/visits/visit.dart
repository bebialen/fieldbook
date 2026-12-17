enum Outcome {
  successful('Successful'),
  followUp('Follow-up'),
  notInterested('Not interested');

  const Outcome(this.label);
  final String label;
}

class Visit {
  const Visit({
    required this.id,
    required this.shop,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.synced = false,
    this.attempts = 0,
    this.retryAt,
  });

  final String id;
  final String shop;
  final Outcome outcome;
  final String note;
  final DateTime createdAt;
  final bool synced;
  final int attempts;
  final DateTime? retryAt;

  factory Visit.fromRow(Map<String, Object?> row) {
    final deadline = row['next_retry_at'] as int?;
    return Visit(
      id: row['id'] as String,
      shop: row['shop_name'] as String,
      outcome: Outcome.values.byName(row['outcome'] as String),
      note: row['note'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      synced: row['sync_status'] == 'synced',
      attempts: row['attempt_count'] as int,
      retryAt: deadline == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(deadline),
    );
  }
}

class Journal {
  const Journal(this.day, this.visits, this.pending);
  final DateTime day;
  final List<Visit> visits;
  final int pending;
  int get synced => visits.where((v) => v.synced).length;
  int get waiting => visits.length - synced;
}
