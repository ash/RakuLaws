# Laws behind roast/S02-one-pass-parsing/less-than.t and misc.t: the programs of Roast itself, each with its value or its error.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law '< as a comparison and as the start of words', (('rand >= 0', True), ('rand < 1', True), ('3 > 0', True), ('~< foo bar >', 'foo bar'), ('+< foo bar >', 2), ('?< foo bar >', True), ('?< >', False), ('~(< foo bar >)', 'foo bar'), ('+(< foo bar >)', 2), ('?(< foo bar >)', True)).List, -> $src, $want { my $got = EVAL $src; alike($got, $want) };
law 'a backslash at the end of a program is refused: as a program of its own with exit status 1 and the word Confused', ('say $\\', '$\\').List, -> $src { my $p = run($*EXECUTABLE, '-e', $src, :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ('out' => same-str($out, ''), 'Confused' => $err.contains('Confused'), 'status' => equal($p.exitcode, 1)) };

done-laws;
