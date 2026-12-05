# Generation audit status

`test/games/generation_manifest_test.dart` classifies every game; `test/games/level_audit_test.dart` proves
generated puzzles are possible. 63 puzzle games still have no audit.

## No testable engine yet (22)
Generation lives inside the screen widget, so there is nothing to call from a test. Move it into an
`*_engine.dart` (pure Dart, seedable `Random`) first, then add an entry to `generatorAudits`:

countdown_math crypto_arithmetic digit_swap_eq gokigen_naname kakurasu_sums letter_grid_swapper masyu math_maze maze_nav_3d mirror_maze norinori number_bonds shikaku sixteen tangram tenner_grid tower_of_hanoi triplets_logic twiddle word_grid_connection word_snake_trail word_wheel

## Engine exists, audit still to write (41)
Each needs either its hidden solution checked against the win rule (cheap) or a small solver (Akari-style):

alphabet_sudoku arithmetic_chain box_completion chain_reaction compound_connect crossword einstein_riddle find_word heyawake inertia interlock_puzzle laser_link letter_bridge lighthouses lock_pattern magnets minesweeper mirror_image one_letter_shift palindrome_builder path_finder path_intersect peg_solitaire pipes polyomino_tiling rotating_maze same_game symbol_logic tangle_fix tapa target_10 tents_and_trees tower_of_london trace_path venn_numbers word_ladder word_ladder_step word_mastermind word_scramble word_search yajilin
