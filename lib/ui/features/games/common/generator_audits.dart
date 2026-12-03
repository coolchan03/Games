import 'dart:math';

import '../binary_puzzle/binary_puzzle_engine.dart';
import '../bridges/bridges_engine.dart';
import '../crown/crown_engine.dart';
import '../fillomino/fillomino_engine.dart';
import '../kakuro/kakuro_engine.dart';
import '../kenken/kenken_engine.dart';
import '../futoshiki/futoshiki_engine.dart';
import '../hitori/hitori_engine.dart';
import '../klotski/klotski_engine.dart';
import '../magic_squares/magic_squares_engine.dart';
import '../nonogram/nonogram_engine.dart';
import '../nurikabe/nurikabe_engine.dart';
import '../skyscrapers/skyscrapers_engine.dart';
import '../slide_puzzle/slide_puzzle_engine.dart';
import '../slitherlink/slitherlink_engine.dart';
import '../sudoku/sudoku_engine.dart';
import '../sum_pyramid/sum_pyramid_engine.dart';
import 'level_audit.dart';

/// Audits that take a generated puzzle and test it against the game's own win
/// condition or an independent check. Each returns one [AuditEntry] per
/// puzzle; [n] is how many random puzzles to generate.
///
/// The generators build a hidden solution first, then derive the clues, so the
/// strongest cheap check is: "does the puzzle's own solution satisfy the
/// game's real win rule, and do the clues agree with it?"
Map<String, List<AuditEntry> Function(int n)> generatorAudits = {
  'hitori': (n) => [
        for (var i = 0; i < n; i++)
          _run('hitori', 'puzzle #$i', () {
            final level = HitoriEngine().generateLevel(size: 5 + i % 3);
            return HitoriEngine.checkVictoryWrapper(
                {'grid': level['grid'], 'shaded': level['solution']});
          }),
      ],
  'nurikabe': (n) => [
        for (var i = 0; i < n; i++)
          _run('nurikabe', 'puzzle #$i', () {
            final level = NurikabeEngine().generateLevel(size: 5 + i % 2);
            return NurikabeEngine.checkVictoryWrapper({'grid': level['solution']});
          }),
      ],
  'skyscrapers': (n) => [
        for (var i = 0; i < n; i++)
          _run('skyscrapers', 'puzzle #$i', () {
            final level = SkyscrapersEngine().generateLevel(size: 4 + i % 2);
            return SkyscrapersEngine.checkVictoryWrapper({
              'grid': level['solution'],
              'top': level['top'],
              'bottom': level['bottom'],
              'left': level['left'],
              'right': level['right'],
            });
          }),
      ],
  'magic_squares': (n) => [
        for (var i = 0; i < n; i++)
          _run('magic_squares', 'puzzle #$i', () {
            final level = MagicSquaresEngine().generatePuzzle(difficulty: 1 + i % 3);
            final s = (level['solution'] as List).map((r) => List<int>.from(r as List)).toList();
            final target = level['targetSum'] as int;
            final size = s.length;
            for (var k = 0; k < size; k++) {
              if (s[k].reduce((a, b) => a + b) != target) return false;
              if (List.generate(size, (r) => s[r][k]).reduce((a, b) => a + b) != target) return false;
            }
            final d1 = List.generate(size, (k) => s[k][k]).reduce((a, b) => a + b);
            final d2 = List.generate(size, (k) => s[k][size - 1 - k]).reduce((a, b) => a + b);
            // Every given number must agree with the solution.
            final puzzle = level['puzzle'] as List;
            for (var r = 0; r < size; r++) {
              for (var c = 0; c < size; c++) {
                final v = (puzzle[r] as List)[c];
                if (v is int && v != 0 && v != s[r][c]) return false;
              }
            }
            return d1 == target && d2 == target;
          }),
      ],
  'futoshiki': (n) => [
        for (var i = 0; i < n; i++)
          _run('futoshiki', 'puzzle #$i', () {
            final l = FutoshikiEngine().generateLevel(size: 4 + i % 2);
            final s = l.solution;
            for (var r = 0; r < l.size; r++) {
              if (s[r].toSet().length != l.size) return false;
              if ({for (var k = 0; k < l.size; k++) s[k][r]}.length != l.size) return false;
              for (var c = 0; c < l.size; c++) {
                final clue = l.clues[r][c];
                if (clue != null && clue != s[r][c]) return false;
                if (c < l.size - 1) {
                  final h = l.hInequalities[r][c];
                  if (h == '<' && !(s[r][c] < s[r][c + 1])) return false;
                  if (h == '>' && !(s[r][c] > s[r][c + 1])) return false;
                }
                if (r < l.size - 1) {
                  final v = l.vInequalities[r][c];
                  if (v == '<' && !(s[r][c] < s[r + 1][c])) return false;
                  if (v == '>' && !(s[r][c] > s[r + 1][c])) return false;
                }
              }
            }
            return true;
          }),
      ],
  'fillomino': (n) => [
        for (var i = 0; i < n; i++)
          _run('fillomino', 'puzzle #$i', () {
            final level = FillominoEngine().generateLevel(size: 4 + i % 3);
            final grid = (level['grid'] as List).map((r) => List<int>.from(r as List)).toList();
            final solution = (level['solution'] as List).map((r) => List<int>.from(r as List)).toList();
            // The givens must agree with the solution, and the solution must win.
            for (var r = 0; r < grid.length; r++) {
              for (var c = 0; c < grid.length; c++) {
                if (grid[r][c] != 0 && grid[r][c] != solution[r][c]) return false;
              }
            }
            return FillominoEngine.checkVictoryWrapper({'grid': solution});
          }),
      ],
  'crown': (n) => [
        for (var i = 0; i < n; i++)
          _run('crown', 'board #$i', () {
            final b = CrownEngine().generateBoard();
            return CrownEngine().isWin(b.size, b.regions, b.solution);
          }),
      ],
  'bridges': (n) => [
        for (var i = 0; i < n; i++)
          _run('bridges', 'board #$i', () {
            final engine = BridgesEngine();
            final b = engine.generateBoard(size: 6 + i % 3);
            return engine.isSolved(b, b.solution);
          }),
      ],
  'kakuro': (_) => [
        for (var l = 1; l <= 20; l++)
          _run('kakuro', 'level $l', () {
            final level = KakuroEngine.campaignLevel(l);
            return KakuroEngine.countSolutions(level, limit: 2) == 1;
          }),
      ],
  'kenken': (n) => [
        for (var i = 0; i < n; i++)
          _run('kenken', 'puzzle #$i', () {
            final level = KenKenEngine().generatePuzzle(size: 4 + i % 2);
            final size = level['size'] as int;
            final s = (level['solution'] as List).map((r) => List<int>.from(r as List)).toList();
            for (var k = 0; k < size; k++) {
              if (s[k].toSet().length != size) return false;
              if ({for (var r = 0; r < size; r++) s[r][k]}.length != size) return false;
            }
            // Each cage's target must be what the solution actually gives.
            for (final cage in level['cageData'] as List) {
              final cells = (cage['cells'] as List).cast<dynamic>();
              // Cage cells are Point(x = column, y = row).
              final vals = [for (final p in cells) s[(p as dynamic).y as int][(p as dynamic).x as int]];
              final op = cage['op'] as String;
              final target = cage['target'] as int;
              final ok = switch (op) {
                '' => vals.length == 1 && vals[0] == target,
                '+' => vals.reduce((a, b) => a + b) == target,
                '×' => vals.reduce((a, b) => a * b) == target,
                '-' => (vals[0] - vals[1]).abs() == target,
                '÷' => (vals[0] ~/ vals[1] == target && vals[0] % vals[1] == 0) ||
                    (vals[1] ~/ vals[0] == target && vals[1] % vals[0] == 0),
                _ => false,
              };
              if (!ok) return false;
            }
            return true;
          }),
      ],
  'binary_puzzle': (n) => [
        for (var i = 0; i < n; i++)
          _run('binary_puzzle', 'board #$i', () {
            final engine = BinaryPuzzleEngine();
            final board = engine.generateBoard(size: 4 + 2 * (i % 2));
            final grid = [for (final row in board.grid) [...row]];
            // Independent backtracking solver; the engine's own validator is
            // the win rule.
            bool fill(int idx) {
              if (idx == board.size * board.size) {
                return engine.isCompleteAndValid(grid, board.size);
              }
              final r = idx ~/ board.size, c = idx % board.size;
              if (grid[r][c] != null) return fill(idx + 1);
              for (final v in [0, 1]) {
                grid[r][c] = v;
                final bad = engine.getInvalidCells(grid, board.size).any((row) => row.any((b) => b));
                if (!bad && fill(idx + 1)) return true;
              }
              grid[r][c] = null;
              return false;
            }

            return fill(0);
          }),
      ],
  'slitherlink': (n) => [
        for (var i = 0; i < n; i++)
          _run('slitherlink', 'puzzle #$i', () {
            final l = SlitherlinkEngine().generateLevel(size: 3 + i % 2);
            if (!SlitherlinkEngine().isValidSingleLoop(l.size, l.solutionHEdges, l.solutionVEdges)) {
              return false;
            }
            // Every numbered cell must count exactly that many solution edges.
            for (var r = 0; r < l.size; r++) {
              for (var c = 0; c < l.size; c++) {
                final clue = l.clues[r][c];
                if (clue == null) continue;
                final edges = (l.solutionHEdges[r][c] ? 1 : 0) +
                    (l.solutionHEdges[r + 1][c] ? 1 : 0) +
                    (l.solutionVEdges[r][c] ? 1 : 0) +
                    (l.solutionVEdges[r][c + 1] ? 1 : 0);
                if (edges != clue) return false;
              }
            }
            return true;
          }),
      ],
  'slide_puzzle': (n) => [
        for (var i = 0; i < n; i++)
          _run('slide_puzzle', 'board #$i', () {
            final board = SlidePuzzleEngine().generateSolvableBoard();
            return _slideSolvable(board, 4) && !SlidePuzzleEngine().isSolved(board);
          }),
      ],
  'klotski': (_) => [
        for (var i = 0; i < KlotskiEngine.levels.length; i++)
          _run('klotski', 'layout #$i', () => KlotskiEngine.isSolvable(KlotskiEngine.levels[i])),
      ],
  'sum_pyramid': (n) => [
        for (var i = 0; i < n; i++)
          _run('sum_pyramid', 'puzzle #$i', () {
            final engine = SumPyramidEngine();
            final level = engine.generateLevel(i % 12);
            return engine.isSolvable(level.isHidden) && level.isHidden.contains(true);
          }),
      ],
  'sudoku': (_) => [
        for (var l = 1; l <= SudokuEngine.campaignLevelCount; l++)
          _run('sudoku', 'level $l', () {
            final p = SudokuEngine.generateCampaignPuzzle(l);
            return SudokuEngine.countSolutions(p.initial, limit: 2) == 1;
          }),
      ],
  'nonogram': (_) => [
        for (var l = 1; l <= NonogramEngine.campaignLevelCount; l++)
          _run('nonogram', 'level $l', () {
            final size = NonogramEngine.sizeForLevel(l);
            final p = NonogramEngine.generateCampaignPuzzle(l);
            return NonogramEngine.countSolutions(p, size, limit: 2) == 1;
          }),
      ],
};

AuditEntry _run(String game, String name, bool Function() check) {
  try {
    return AuditEntry(game, name, check() ? AuditStatus.proven : AuditStatus.impossible);
  } catch (e) {
    return AuditEntry(game, name, AuditStatus.impossible, 'threw $e');
  }
}

/// Classic 15-puzzle parity: reachable from solved iff the permutation parity
/// matches the blank's row (counted from the bottom). Independent of the
/// engine's shuffle, which only makes legal moves.
bool _slideSolvable(List<int> board, int size) {
  var inversions = 0;
  for (var i = 0; i < board.length; i++) {
    for (var j = i + 1; j < board.length; j++) {
      if (board[i] != 0 && board[j] != 0 && board[i] > board[j]) inversions++;
    }
  }
  final blankRowFromBottom = size - board.indexOf(0) ~/ size;
  return size.isOdd
      ? inversions.isEven
      : (blankRowFromBottom.isOdd ? inversions.isEven : inversions.isOdd);
}

// Used by tests that want the Random type without importing dart:math twice.
typedef AuditRandom = Random;
