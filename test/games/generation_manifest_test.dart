import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle/data/game_registry.dart';
import 'package:puzzle/data/generation_manifest.dart';
import 'package:puzzle/ui/features/games/common/level_audit.dart';
import 'package:puzzle/ui/features/games/hitori/hitori_engine.dart';

/// The build-time guarantee that generated puzzles are possible:
///  * every registered game is classified (so new games force a decision),
///  * every audit belongs to a game classified as a puzzle,
///  * the number of puzzles still waiting for an audit can only go down.
///
/// Lower [pendingAuditBudget] whenever you add an audit in `levelAudits`.
const int pendingAuditBudget = 63;

void main() {
  final ids = {for (final g in allGamesMetadata) g.id};

  test('every registered game is classified, and nothing stale is listed', () {
    expect(ids.difference(generationManifest.keys.toSet()), isEmpty,
        reason: 'add these to lib/data/generation_manifest.dart');
    expect(generationManifest.keys.toSet().difference(ids), isEmpty);
  });

  test('audits only exist for puzzle games', () {
    for (final id in levelAudits.keys) {
      expect(generationManifest[id], GenerationKind.puzzle, reason: id);
    }
  });

  test('puzzles awaiting an audit never grow', () {
    final puzzles = [
      for (final e in generationManifest.entries)
        if (e.value == GenerationKind.puzzle) e.key
    ];
    final pending = puzzles.where((id) => !levelAudits.containsKey(id)).toList()..sort();
    // ignore: avoid_print
    print('${puzzles.length} puzzle games, ${puzzles.length - pending.length} audited, '
        '${pending.length} pending: ${pending.join(' ')}');
    expect(pending.length, lessThanOrEqualTo(pendingAuditBudget),
        reason: 'a puzzle was added without an audit (or an audit was removed)');
    if (pending.length < pendingAuditBudget) {
      // ignore: avoid_print
      print('Lower pendingAuditBudget to ${pending.length}.');
    }
  });

  test('audits can actually fail (a broken solution is rejected)', () {
    final level = HitoriEngine().generateLevel(size: 5);
    expect(HitoriEngine.checkVictoryWrapper(
        {'grid': level['grid'], 'shaded': level['solution']}), isTrue);
    // Nothing shaded leaves duplicates in the grid, so the rule must reject it.
    final none = [for (final row in level['grid'] as List) [for (final _ in row as List) false]];
    expect(HitoriEngine.checkVictoryWrapper({'grid': level['grid'], 'shaded': none}), isFalse);
  });
}
