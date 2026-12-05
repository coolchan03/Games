import 'dart:collection';
import 'dart:math' show Point;
import '../akari/akari_engine.dart';
import '../black_box/black_box_engine.dart';
import '../block_escape/block_escape_engine.dart';
import '../classic_maze/classic_maze_engine.dart';
import '../code_breaker/code_breaker_engine.dart';
import '../color_flood/color_flood_engine.dart';
import '../compass_maze/compass_maze_engine.dart';
import '../conundrum_anagram/conundrum_anagram_engine.dart';
import '../cryptogram/cryptogram_engine.dart';
import '../detective_casebook/casebook_engine.dart';
import '../dominosa/dominosa_engine.dart';
import '../hue_sort/hue_sort_engine.dart';
import '../kurodoko/kurodoko_engine.dart';
import '../alphabet_sudoku/alphabet_sudoku_engine.dart';
import '../lighthouses/lighthouses_engine.dart';
import '../magnets/magnets_engine.dart';
import '../math_path/math_path_engine.dart';
import '../path_finder/path_finder_engine.dart';
import '../peg_solitaire/peg_solitaire_engine.dart';
import '../rotating_maze/rotating_maze_engine.dart';
import '../tower_of_london/tower_of_london_engine.dart';
import '../tapa/tapa_engine.dart';
import '../missing_operator/missing_operator_engine.dart';
import '../signpost/signpost_engine.dart';
import '../sum_snake/sum_snake_engine.dart';
import '../target_number/target_number_engine.dart';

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
import 'level_kit.dart';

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
  'classic_maze': (_) => [
        for (var l = 1; l <= ClassicMazeEngine.campaignLevelCount; l++)
          _run('classic_maze', 'level $l', () {
            final m = ClassicMazeEngine.campaignLevel(l);
            return _gridReachable(m.grid, m.startR, m.startC, m.exitR, m.exitC);
          }),
      ],
  'compass_maze': (n) => [
        for (var i = 0; i < n; i++)
          _run('compass_maze', 'maze #$i', () {
            final m = CompassMazeEngine().generateLevel();
            return _gridReachable(m.grid, m.startR, m.startC, m.exitR, m.exitC);
          }),
      ],
  'code_breaker': (n) => [
        for (final mode in [...CodeBreakerMode.all, ...CodeBreakerMode.levels])
          for (var i = 0; i < 3; i++)
            _run('code_breaker', '${mode.name} #$i', () {
              final game = CodeBreakerGame(mode);
              if (!game.isValid(game.secret)) return false;
              // Playing only consistent guesses must crack the code in time.
              for (var g = 0; g < mode.maxGuesses && !game.won; g++) {
                final guess = game.hint();
                if (guess == null) return false;
                game.submit(guess);
              }
              return game.won;
            }),
      ],
  'cryptogram': (n) => [
        for (var i = 0; i < n; i++)
          _run('cryptogram', 'puzzle #$i', () {
            final p = CryptogramEngine().generatePuzzle();
            final original = p['original'] as String, encoded = p['encoded'] as String;
            if (original.length != encoded.length) return false;
            final mapping = <String, String>{}; // encoded -> original
            for (var k = 0; k < original.length; k++) {
              final o = original[k], e = encoded[k];
              if (!RegExp('[A-Za-z]').hasMatch(o)) {
                if (o != e) return false; // punctuation stays put
                continue;
              }
              if (mapping.putIfAbsent(e, () => o) != o) return false;
            }
            // A real cipher: no two letters share a code, and the real mapping wins.
            if (mapping.values.toSet().length != mapping.length) return false;
            return CryptogramEngine().checkWin(original, mapping, encoded);
          }),
      ],
  'conundrum_anagram': (n) => [
        for (var i = 0; i < n; i++)
          _run('conundrum_anagram', 'round #$i', () {
            final r = ConundrumAnagramEngine.generateRound();
            List<String> letters(String x) => x.toUpperCase().split('')..sort();
            return r.solution.length >= 6 &&
                r.scrambled != r.solution &&
                letters(r.scrambled).join() == letters(r.solution).join();
          }),
      ],
  'hue_sort': (n) => [
        for (var i = 0; i < n; i++)
          _run('hue_sort', 'level #$i', () {
            final l = HueSortEngine().generateLevel(size: 4 + i % 3);
            final a = l.colors.map((c) => c.toARGB32()).toList()..sort();
            final b = l.solution.map((c) => c.toARGB32()).toList()..sort();
            // Same tiles, and the locked ones already sit where they belong.
            if (a.length != b.length) return false;
            for (var k = 0; k < a.length; k++) {
              if (a[k] != b[k]) return false;
            }
            return l.fixedIndices.every((k) => l.colors[k] == l.solution[k]);
          }),
      ],
  'math_path': (n) => [
        for (var i = 0; i < n; i++)
          _run('math_path', 'level #$i', () {
            final l = MathPathEngine().generateLevel(size: 4 + i % 3);
            if (l.solutionPath.isEmpty) return false;
            var sum = 0;
            Point<int>? prev;
            for (final p in l.solutionPath) {
              if (p.x < 0 || p.y < 0 || p.x >= l.size || p.y >= l.size) return false;
              if (prev != null && (p.x - prev.x).abs() + (p.y - prev.y).abs() != 1) return false;
              sum += l.grid[p.y][p.x];
              prev = p;
            }
            return sum == l.targetSum;
          }),
      ],
  'kurodoko': (n) => [
        for (var i = 0; i < n; i++)
          _run('kurodoko', 'puzzle #$i', () {
            final p = KurodokoEngine.generatePuzzle(size: 5 + i % 3);
            for (var r = 0; r < p.size; r++) {
              for (var c = 0; c < p.size; c++) {
                p.grid[r][c].state = p.solutionBlack[r][c]
                    ? KurodokoCellState.black
                    : KurodokoCellState.white;
              }
            }
            return KurodokoEngine.isSolved(p.grid, p.size);
          }),
      ],
  'detective_casebook': (n) => [
        for (var i = 1; i <= n; i++)
          _run('detective_casebook', 'case #$i', () => DetectiveCasebook.generate(i).countSolutions() == 1),
      ],
  'dominosa': (n) => [
        for (var i = 0; i < n; i++)
          _run('dominosa', 'puzzle #$i', () {
            final level = DominosaEngine().generateLevel(maxVal: 2 + i % 3);
            final grid = (level['grid'] as List).map((r) => List<int>.from(r as List)).toList();
            return _dominosaSolvable(grid, level['maxVal'] as int);
          }),
      ],
  'akari': (n) => [
        for (var i = 0; i < n; i++)
          _run('akari', 'puzzle #$i', () {
            final level = AkariEngine().generateLevel(size: 5);
            final grid = (level['grid'] as List).map((r) => List<int>.from(r as List)).toList();
            return _akariSolvable(grid);
          }),
      ],
  'black_box': (n) => [
        for (var i = 0; i < n; i++)
          _run('black_box', 'game #$i', () {
            final g = BlackBoxGame(n: 6 + i % 3, balls: 3 + i % 3);
            return g.hidden.length == g.balls && g.hidden.every((c) => c >= 0 && c < g.n * g.n);
          }),
      ],
  'color_flood': (n) => [
        for (var i = 0; i < n; i++)
          _run('color_flood', 'grid #$i', () {
            final engine = ColorFloodEngine();
            final grid = engine.generateGrid(8 + i % 5);
            // Always finishable: repeatedly flood the colour that borders the
            // flooded region most often.
            final n = grid.length;
            for (var move = 0; move < 400 && !engine.isSolved(grid); move++) {
              final current = grid[0][0];
              final region = <int>{0};
              final stack = [0];
              final counts = <int, int>{};
              while (stack.isNotEmpty) {
                final cell = stack.removeLast();
                final r = cell ~/ n, c = cell % n;
                for (final (dr, dc) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
                  final nr = r + dr, nc = c + dc;
                  if (nr < 0 || nc < 0 || nr >= n || nc >= n) continue;
                  if (grid[nr][nc] == current) {
                    if (region.add(nr * n + nc)) stack.add(nr * n + nc);
                  } else {
                    counts[grid[nr][nc]] = (counts[grid[nr][nc]] ?? 0) + 1;
                  }
                }
              }
              if (counts.isEmpty) break;
              final next = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
              engine.floodFill(grid, 0, 0, current, next);
            }
            return engine.isSolved(grid);
          }),
      ],
  'block_escape': (n) => [
        for (var i = 0; i < n ~/ 4; i++)
          _run('block_escape', 'puzzle #$i', () {
            final engine = BlockEscapeEngine();
            final level = engine.generatePuzzle();
            final r = solvePuzzle(_BlockEscapePuzzle(engine), level.blocks, maxNodes: 60000);
            return r.status == Solvability.solvable;
          }),
      ],
  'target_number': (n) => [
        for (var i = 0; i < n; i++)
          _run('target_number', 'puzzle #$i', () {
            final engine = TargetNumberEngine();
            final p = engine.generatePuzzle();
            return engine.hasSolution(List<int>.from(p['numbers'] as List), p['target'] as int);
          }),
      ],
  'missing_operator': (n) => [
        for (var i = 0; i < n; i++)
          _run('missing_operator', 'problem #$i', () {
            final engine = MissingOperatorEngine();
            final p = engine.generateProblem();
            // The hidden operators must reproduce the shown result.
            return engine.check(p.operands, p.operators, p.result);
          }),
      ],
  'signpost': (_) => [
        for (var l = 1; l <= 20; l++)
          () {
            final count = SignpostLevels.build(l).countSolutions(limit: 2);
            // 0 means the search budget ran out, not that none exists.
            return AuditEntry('signpost', 'level $l',
                count >= 1 ? AuditStatus.proven : AuditStatus.unverified);
          }(),
      ],
  'sum_snake': (n) => [
        for (var i = 0; i < n; i++)
          _run('sum_snake', 'level #$i', () {
            final level = SumSnakeEngine().generateLevel();
            final grid = (level['grid'] as List).map((r) => List<int>.from(r as List)).toList();
            final target = level['targetSum'] as int;
            // Some path of 3-5 touching cells adds up to the target.
            bool walk(int r, int c, Set<int> seen, int sum, int len) {
              if (len >= 3 && sum == target) return true;
              if (len == 5) return false;
              for (final (dr, dc) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
                final nr = r + dr, nc = c + dc;
                if (nr < 0 || nc < 0 || nr >= grid.length || nc >= grid.length) continue;
                if (!seen.add(nr * grid.length + nc)) continue;
                if (walk(nr, nc, seen, sum + grid[nr][nc], len + 1)) return true;
                seen.remove(nr * grid.length + nc);
              }
              return false;
            }

            for (var r = 0; r < grid.length; r++) {
              for (var c = 0; c < grid.length; c++) {
                if (walk(r, c, {r * grid.length + c}, grid[r][c], 1)) return true;
              }
            }
            return false;
          }),
      ],
  'tapa': (n) => [
        for (var i = 0; i < n; i++)
          _run('tapa', 'puzzle #$i', () {
            final p = TapaEngine.generatePuzzle(size: 5 + i % 3);
            for (var r = 0; r < p.size; r++) {
              for (var c = 0; c < p.size; c++) {
                p.grid[r][c].state = p.solutionBlack[r][c] ? TapaCellState.black : TapaCellState.white;
              }
            }
            return TapaEngine.isSolved(p.grid, p.size);
          }),
      ],
  'magnets': (n) => [
        for (var i = 0; i < n ~/ 2; i++)
          _run('magnets', 'puzzle #$i', () {
            final level = MagnetsEngine().generateLevel(rows: 4, cols: 4 + i % 2);
            final dominoes = (level['dominoes'] as List)
                .map((d) => (d as List).map((c) => List<int>.from(c as List)).toList())
                .toList();
            // Every domino is +-, -+ or blank: try all assignments.
            final states = List.filled(dominoes.length, 0);
            bool search(int k) {
              if (k == states.length) {
                return MagnetsEngine.checkVictoryWrapper({
                  'dominoes': dominoes,
                  'states': List<int>.of(states),
                  'rowPos': level['rowPos'],
                  'rowNeg': level['rowNeg'],
                  'colPos': level['colPos'],
                  'colNeg': level['colNeg'],
                });
              }
              for (var v = 0; v < 3; v++) {
                states[k] = v;
                if (search(k + 1)) return true;
              }
              return false;
            }

            return search(0);
          }),
      ],
  'alphabet_sudoku': (n) => [
        for (var i = 0; i < n ~/ 2; i++)
          _run('alphabet_sudoku', 'puzzle #$i', () {
            final engine = AlphabetSudokuEngine(size: i.isEven ? 4 : 6);
            final puzzle = engine.createPuzzle(engine.generateBoard());
            final b = [for (final row in puzzle) [...row]];
            final size = engine.size;
            // Cells are 0 when empty; the given ones must be consistent and
            // the grid must be completable under the engine's own rule.
            bool fill(int idx) {
              if (idx == size * size) return true;
              final r = idx ~/ size, c = idx % size;
              if (b[r][c] != 0) return fill(idx + 1);
              for (var v = 1; v <= size; v++) {
                if (!engine.isValid(b, r, c, v)) continue;
                b[r][c] = v;
                if (fill(idx + 1)) return true;
              }
              b[r][c] = 0;
              return false;
            }

            return fill(0);
          }),
      ],
  'lighthouses': (n) => [
        for (var i = 0; i < n ~/ 2; i++)
          _run('lighthouses', 'puzzle #$i', () {
            final level = LighthousesEngine().generateLevel();
            final clues = (level['clues'] as List).map((r) => List<int?>.from(r as List)).toList();
            final size = clues.length;
            final ships = List.generate(size, (_) => List.filled(size, false));
            final cells = [
              for (var r = 0; r < size; r++)
                for (var c = 0; c < size; c++)
                  if (clues[r][c] == null) (r, c)
            ];
            bool search(int k) {
              if (k == cells.length) {
                return LighthousesEngine.checkVictoryWrapper({'clues': clues, 'ships': ships});
              }
              final (r, c) = cells[k];
              for (final v in [false, true]) {
                ships[r][c] = v;
                if (search(k + 1)) return true;
              }
              ships[r][c] = false;
              return false;
            }

            return cells.length <= 22 && search(0);
          }),
      ],
  'path_finder': (n) => [
        for (var i = 0; i < n; i++)
          _run('path_finder', 'level #$i', () {
            // The level *is* the path to retrace: it must be continuous,
            // self-avoiding, on the board, and accepted by the win rule.
            final engine = PathFinderEngine();
            final path = engine.generateLevel();
            if (path.length < 10 || path.toSet().length != path.length) return false;
            for (var k = 0; k < path.length; k++) {
              final p = path[k];
              if (p.x < 0 || p.y < 0 || p.x >= engine.size || p.y >= engine.size) return false;
              if (k > 0 && (p.x - path[k - 1].x).abs() + (p.y - path[k - 1].y).abs() != 1) return false;
            }
            return engine.isLevelComplete(List.of(path), path);
          }),
      ],
  'rotating_maze': (n) => [
        for (var i = 0; i < n; i++)
          _run('rotating_maze', 'maze #$i', () {
            final m = RotatingMazeEngine().generateLevel();
            // Rotating the board never changes which squares connect.
            return _gridReachable(m.grid, m.startR, m.startC, m.exitR, m.exitC);
          }),
      ],
  'tower_of_london': (n) => [
        for (var i = 0; i < n; i++)
          _run('tower_of_london', 'puzzle #$i', () {
            final engine = TowerOfLondonEngine();
            final p = engine.generatePuzzle();
            // solve() is a breadth-first search: a positive count is a proof.
            return engine.solve(p['start']!, p['target']!) >= 1;
          }),
      ],
  'peg_solitaire': (_) => [
        for (var l = 1; l <= PegLevels.specs.length; l++)
          () {
            final base = PegLevels.build(l);
            final work = PegLevels.build(l);
            final r = solveDepthFirst(_PegPuzzle(work), List<bool>.of(base.pegs), maxNodes: 150000);
            return AuditEntry('peg_solitaire', 'level $l', fromSolve(r.status));
          }(),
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

bool _gridReachable(List<List<int>> grid, int sr, int sc, int er, int ec) {
  final seen = <int>{sr * grid.length + sc};
  final queue = Queue<(int, int)>()..add((sr, sc));
  while (queue.isNotEmpty) {
    final (r, c) = queue.removeFirst();
    if (r == er && c == ec) return true;
    for (final (dr, dc) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final nr = r + dr, nc = c + dc;
      if (nr < 0 || nc < 0 || nr >= grid.length || nc >= grid[0].length) continue;
      if (grid[nr][nc] != 0 || !seen.add(nr * grid.length + nc)) continue;
      queue.add((nr, nc));
    }
  }
  return false;
}

/// Can the grid of numbers be tiled by dominoes so each value pair appears once?
bool _dominosaSolvable(List<List<int>> grid, int maxVal) {
  final rows = grid.length, cols = grid[0].length;
  final used = <String>{};
  final taken = List.generate(rows, (_) => List.filled(cols, false));
  bool place(int idx) {
    while (idx < rows * cols && taken[idx ~/ cols][idx % cols]) {
      idx++;
    }
    if (idx == rows * cols) return true;
    final r = idx ~/ cols, c = idx % cols;
    for (final (dr, dc) in const [(0, 1), (1, 0)]) {
      final nr = r + dr, nc = c + dc;
      if (nr >= rows || nc >= cols || taken[nr][nc]) continue;
      final a = grid[r][c], b = grid[nr][nc];
      final key = a < b ? '$a-$b' : '$b-$a';
      if (!used.add(key)) continue;
      taken[r][c] = taken[nr][nc] = true;
      if (place(idx + 1)) return true;
      taken[r][c] = taken[nr][nc] = false;
      used.remove(key);
    }
    return false;
  }

  return place(0);
}

/// Brute-force Akari: some placement of bulbs satisfies the engine's win rule.
bool _akariSolvable(List<List<int>> grid) {
  final size = grid.length;
  final empties = [
    for (var r = 0; r < size; r++)
      for (var c = 0; c < size; c++)
        if (grid[r][c] == -2) (r, c)
  ];
  if (empties.length > 22) return false; // keep the audit bounded
  final bulbs = List.generate(size, (_) => List.filled(size, false));
  bool search(int k) {
    if (k == empties.length) {
      final lit = AkariEngine.calculateLit(grid, bulbs);
      return AkariEngine.checkVictory(grid, bulbs, lit);
    }
    final (r, c) = empties[k];
    for (final v in [false, true]) {
      bulbs[r][c] = v;
      if (search(k + 1)) return true;
    }
    bulbs[r][c] = false;
    return false;
  }

  return search(0);
}

/// Sliding-block position graph built from the engine's own move rule.
class _BlockEscapePuzzle extends SearchPuzzle<List<Block>> {
  _BlockEscapePuzzle(this.engine);
  final BlockEscapeEngine engine;
  @override
  String key(List<Block> s) =>
      (s.map((b) => '${b.id}:${b.x},${b.y}').toList()..sort()).join('|');
  @override
  bool isGoal(List<Block> s) => engine.isSolved(s.firstWhere((b) => b.isTarget));
  @override
  Iterable<List<Block>> successors(List<Block> s) sync* {
    for (var i = 0; i < s.length; i++) {
      final b = s[i];
      final steps = b.orientation == BlockOrientation.horizontal
          ? const [(1, 0), (-1, 0)]
          : const [(0, 1), (0, -1)];
      for (final (dx, dy) in steps) {
        if (!engine.canMoveTo(b, b.x + dx, b.y + dy, s)) continue;
        yield [...s]..[i] = b.copyWith(x: b.x + dx, y: b.y + dy);
      }
    }
  }
}

/// Peg Solitaire positions (which holes hold a peg); goal: a single peg left.
class _PegPuzzle extends SearchPuzzle<List<bool>> {
  _PegPuzzle(this.board);
  final PegBoard board;
  @override
  String key(List<bool> s) => s.map((b) => b ? '1' : '0').join();
  @override
  bool isGoal(List<bool> s) => s.where((p) => p).length == 1;
  @override
  Iterable<List<bool>> successors(List<bool> s) sync* {
    // The board is shared and the consumer expands children between our
    // yields, so restore this position before every query.
    void restore() {
      for (var i = 0; i < s.length; i++) {
        board.pegs[i] = s[i];
      }
    }

    for (var from = 0; from < s.length; from++) {
      if (!s[from]) continue;
      restore();
      final targets = board.targets(from);
      for (final to in targets) {
        restore();
        board.move(from, to);
        yield List<bool>.of(board.pegs);
      }
    }
  }
}
