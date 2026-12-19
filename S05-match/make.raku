# Laws behind roast/S05-match/make.t and raku.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @words = words-domain(:n(60));
my @values = (|ints(:n(10)), |small-rats(:n(10)), 'text', '', True, False, (1, 2), [1, [2]], { :a(1) }, :b(2).Pair, Int, Any, 1 .. 3);

law 'what make is given is what .made returns', @values, -> $v {
    my $m = 'x' ~~ / x { make $v } /;
    ('made' => $m.made === $v || alike($m.made, $v), 'ast' => $m.ast === $m.made || alike($m.ast, $m.made), 'the text stays' => same-str(~$m, 'x')) };
law '.make on a match does the same',       @values, -> $v {
    my $m = 'x' ~~ / x /;
    $m.make($v);
    $m.made === $v || alike($m.made, $v) };
law 'a match nothing was made of gives an undefined .made', @words, -> $w { !($w ~~ / . /).made.defined };
law 'the last make wins',                   pairs-of((1 .. 9).list, (1 .. 9).list, :n(40)), -> $a, $b {
    equal(('xy' ~~ / x { make $a } y { make $b } /).made, $b) };
law 'each match keeps what was made of it', @words, -> $w {
    my token letter { . { make $/.ord } }
    my $m = $w ~~ / ^ <letter>+ $ { make $<letter>.map(*.made).sum } /;
    ('inner' => alike($m<letter>.map(*.made).List, $w.comb.map(*.ord).List), 'outer' => equal($m.made, $w.comb.map(*.ord).sum)) };

# .raku.
my grammar Sum { rule TOP { ^ <number>+ % <operator> $ }; token number { \d+ }; token operator { <[+*/-]> } }
my @sums = (^12).map({ (^(1 + rnd(3))).map({ rnd(100) }).join(' + ') }).eager;
law 'a Match comes back from its .raku', (|@sums, |@words.head(12)), -> $s {
    my $m = $s.contains('+') || $s ~~ / ^ \d+ $ / ?? Sum.parse($s) !! ($s ~~ / (.) <alpha>* $<rest>=[ .* ] /);
    alike(EVAL($m.raku), $m) };
law '.gist of a match shows its text and its captures', pairs-of(@words, @words, :n(60)), -> $a, $b {
    my $m = "$a-$b" ~~ / (<-[-]>+) '-' $<right>=[.+] /;
    same-str($m.gist, "｢$a-$b｣\n 0 => ｢$a｣\n right => ｢$b｣") };

done-laws;
