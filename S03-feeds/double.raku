# Laws behind roast/S03-feeds/basic.t and S05-transliteration/trans.t: ==>> and <<==, which add to what is there, a feed
# into *, and a feed into the arguments of a call.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @two = (int-lists(:n(8)) X (<a b c>, (), (1,), (0, 2, 4, 6, 8))).map({ (.[0].List, .[1].List) }).List;
law '@odds ==>> @even puts the odds behind what is in @even', @two, -> $l, $m { alike(EVAL('my @odds = @$l; my @even = @$m; my @r = do { @odds ==>> @even }; (@r.List, @even.List)'), ((|$m, |$l), (|$m, |$l))) };
law '@odds <<== @even puts the evens behind what is in @odds', @two, -> $l, $m { alike(EVAL('my @odds = @$l; my @even = @$m; my @r = do { @odds <<== @even }; (@r.List, @odds.List)'), ((|$l, |$m), (|$l, |$m))) };
law 'a feed into * is kept for @(*)', @two, -> $l, $m { alike(EVAL('my @data = @$l; @data ==> *; @(*).List'), $l.List) };
law 'and a second feed with ==>> adds to it', @two, -> $l, $m { alike(EVAL('my @a = @$l; my @b = @$m; @a ==> *; @b ==>> *; @(*).List'), (|$l, |$m)) };
law 'f(<== LIST) is f with the elements as its arguments', (('abc', 'a' => 'A'), ('banana', 'a' => 'o'), ('abc', 'x' => 'y')), -> $s, $p { my ($k, $v) = $p.kv; same-str(EVAL('$s.trans(<== $k => $v)'), $s.trans($k => $v)) };

done-laws;
