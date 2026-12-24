import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
import '../family/permissions.dart';
import '../generated/protocol.dart';

/// Totals for the budget bars. Every family member sees how much the whole
/// family spent per category, even on accounts they may not open, but never
/// the entries behind the totals.
class BudgetEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The family's expenses from [fromMs] up to (not including) [toMs],
  /// added up per category and currency. The phone sends the bounds of the
  /// month in its own time, as milliseconds since 1970, which is how an
  /// entry's day is saved.
  Future<List<CategorySpent>> spent(
    Session session,
    int fromMs,
    int toMs,
  ) async {
    final ctx = await loadContext(session);
    final rows = await session.db.unsafeQuery(
      '''
SELECT d->>'categoryId' AS category, d->>'currencyId' AS currency,
       SUM((d->>'amount')::bigint)::bigint AS total
FROM (
  SELECT data::jsonb AS d FROM sync_record
  WHERE "familyId" = @family AND kind = @kind AND deleted = false
) e
WHERE d->>'type' = 'expense'
  AND d->>'categoryId' IS NOT NULL
  AND (d->>'date')::bigint >= @from AND (d->>'date')::bigint < @to
GROUP BY 1, 2
''',
      parameters: QueryParameters.named({
        'family': ctx.family.id!,
        'kind': kindEntry,
        'from': fromMs,
        'to': toMs,
      }),
    );
    return [
      for (final r in rows)
        CategorySpent(
          categoryId: r[0] as String,
          currencyId: r[1] as String,
          amount: (r[2] as num).toInt(),
        ),
    ];
  }
}
