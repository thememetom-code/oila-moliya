import 'package:serverpod/serverpod.dart';

import '../family/family_service.dart';
import '../family/permissions.dart';
import '../generated/protocol.dart';

/// Totals for the Hisobot tab. A member allowed the full family report gets
/// the whole family's income and spending per month, category, currency and
/// member, even on accounts they may not open, but never the entries.
class ReportEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The most months asked for in one call.
  static const maxMonths = 12;

  /// [bounds] are the starts of consecutive months and the start of the
  /// month after the last one, as milliseconds since 1970 in the phone's own
  /// time (how an entry's day is saved). Month i runs from bounds[i] up to
  /// (not including) bounds[i + 1].
  Future<List<ReportTotal>> totals(Session session, List<int> bounds) async {
    final ctx = await loadContext(session);
    if (!ctx.canSeeFullReport) {
      throw familyError(
        'not_allowed',
        'Oilaning toʻliq hisobotini koʻrishga ruxsat yoʻq.',
      );
    }
    if (bounds.length < 2 || bounds.length > maxMonths + 1) {
      throw familyError('bad_request', 'Oylar notoʻgʻri berildi.');
    }
    for (var i = 1; i < bounds.length; i++) {
      if (bounds[i] <= bounds[i - 1]) {
        throw familyError('bad_request', 'Oylar notoʻgʻri berildi.');
      }
    }
    final out = <ReportTotal>[];
    for (var i = 0; i < bounds.length - 1; i++) {
      final rows = await session.db.unsafeQuery(
        '''
SELECT d->>'type' AS type, d->>'categoryId' AS category,
       d->>'currencyId' AS currency, e."createdBy" AS who,
       SUM((d->>'amount')::bigint)::bigint AS total
FROM (
  SELECT data::jsonb AS d, "createdBy" FROM sync_record
  WHERE "familyId" = @family AND kind = @kind AND deleted = false
) e
WHERE d->>'type' IN ('expense', 'income')
  AND (d->>'date')::bigint >= @from AND (d->>'date')::bigint < @to
GROUP BY 1, 2, 3, 4
''',
        parameters: QueryParameters.named({
          'family': ctx.family.id!,
          'kind': kindEntry,
          'from': bounds[i],
          'to': bounds[i + 1],
        }),
      );
      for (final r in rows) {
        out.add(
          ReportTotal(
            monthIndex: i,
            type: r[0] as String,
            categoryId: r[1] as String?,
            currencyId: r[2] as String,
            createdBy: (r[3] as String?) ?? '',
            amount: (r[4] as num).toInt(),
          ),
        );
      }
    }
    return out;
  }
}
