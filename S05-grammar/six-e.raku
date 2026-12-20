# Laws behind roast/S05-grammar/parse_and_parsefile-6e.t and namespace-6e.t: from language version 6.e on a parse that fails
# gives a Failure with X::Syntax::Confused, which says how far it came.
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

grammar Digits  { token TOP { \d+ } }
grammar Comments { token TOP { [ || [ <line> ]+ ] }; token line { ^^ '#' \N+ [ \n | $ ] } }
class   Base    {}
my $dir = $*TMPDIR.add("laws-six-e-grammar-$*PID"); $dir.mkdir; END { if $dir.e { .unlink for $dir.dir; $dir.rmdir } }

my @text = 'abc123xyz', '123', '123xyz', '', 'abc', '1 2', 'x1', |(^150).map({ (^(1 + rnd(5))).map({ one-of(('1', '2', '0', 'a', 'z', ' ')) }).join });
law 'a parse that fails gives a Failure with X::Syntax::Confused, one that works a Match', @text, -> $s {
    my $m = Digits.parse($s); my $fine = so $s ~~ /^ \d+ $/; my $f = $dir.add('text'); $f.spurt($s); my $p = Digits.parsefile($f.Str);
    my @r = 'parse' => ($fine ?? $m ~~ Match && ~$m eq $s !! $m ~~ Failure && $m.exception ~~ X::Syntax::Confused), 'false' => ?$m === $fine,
            'parsefile' => ($fine ?? $p ~~ Match && ~$p eq $s !! $p ~~ Failure && $p.exception ~~ X::Syntax::Confused), 'false too' => ?$p === $fine;
    @r.List };

# A text of $n good lines (each a # and a word), a bad line, and $m good lines again. Roast's own has three, the bad one and one more.
sub good($i, $w) { '# ' ~ 'l' x $w ~ $i }
sub text($n, $m, $w) { (|(1 .. $n).map({ good($_, $w) }), 'l4', |(1 .. $m).map({ good($_ + 4, $w) })).map(* ~ "\n").join }
my @stopped = ((1 .. 6) X (0, 1, 3) X (1, 2, 7)).list;
law 'the exception gives the line and the place where the parse stopped: the end of the last good line', @stopped, -> ($n, $m, $w) {
    my $r = Comments.parse(text($n, $m, $w)); my $x = $r.exception; $r.so;
    ('a Failure' => $r ~~ Failure, 'the type' => $x ~~ X::Syntax::Confused, 'line' => $x.line == $n, 'pos' => $x.pos == $n * good(1, $w).chars + $n - 1) };
law '.pre is the text of the line before that place, and .post <EOL> at the end of a line', @stopped, -> ($n, $m, $w) {
    my $r = Comments.parse(text($n, $m, $w)); my $x = $r.exception; $r.so;
    ('pre' => same-str(~$x.pre, good($n, $w)), 'post' => same-str(~$x.post, '<EOL>')) };

# The class Grammar over a grammar is the one of 6.e, and a program may have a Grammar of its own.
law 'a grammar stands on the Grammar of 6.e', (Digits, Comments, grammar { token TOP { a } }).map({ .^name => $_ }).list, -> (:key($), :value($g)) { $g.^mro.first(*.^name eq 'Grammar').^ver.Str eq '6.e' };
# A table: declarations that must work.
law 'a program may declare a grammar named Grammar', ('grammar Grammar { }; 1', 'my grammar Grammar { }; 1', 'my grammar Grammar { token TOP { a } }; Grammar.parse("a").so ?? 1 !! 0').list, -> $code { EVAL("use v6.e.PREVIEW; $code") == 1 };

done-laws;
