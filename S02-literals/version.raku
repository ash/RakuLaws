# Laws behind roast/S02-literals/version.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Versions as lists of small numbers; small ones often, so that equal parts are common.
my @parts = (^150).map({ [ (^(1 + rnd(4))).map({ rnd(3) ?? rnd(3) !! rnd(40) }) ].item }).list;
my @two   = pairs-of(@parts, @parts, :n(300));
sub ver($p) { Version.new($p.join('.')) }
sub trimmed($p) { my @t = $p.list; @t.pop while @t > 1 && @t[*-1] == 0; @t }
# Part by part, the shorter one padded with zeros.
sub by-parts($a, $b) { my $n = max(+$a, +$b); ((|$a, |(0 xx $n - $a))  Z<=>  (|$b, |(0 xx $n - $b))).first(* != Same) // Same }

law 'a version literal is the Version of its text', @parts, -> $p { alike(EVAL('v' ~ $p.join('.')), ver($p)) && EVAL('v' ~ $p.join('.')) ~~ Version };
law 'a Version stringifies to its text and gists with a v', @parts, -> $p { same-str(ver($p).Str, $p.join('.')) && same-str(ver($p).gist, 'v' ~ $p.join('.')) };
law 'parts gives the numbers back',                 @parts, -> $p { alike(ver($p).parts.List, $p.List) };
law 'Version.raku EVALs back to the Version',       @parts, -> $p { alike(ver($p).raku.EVAL, ver($p)) };
law 'Version.new(Str) of the Str of a Version is that Version', @parts, -> $p { alike(Version.new(ver($p).Str), ver($p)) };
law 'a trailing + or - is kept and makes a different version', @parts, -> $p { my $t = $p.join('.');
    ('+' => same-str(EVAL("v$t+").Str, "$t+"), 'plus' => EVAL("v$t+").plus === True, 'no plus' => ver($p).plus === False,
     'not eqv' => !(EVAL("v$t+") eqv ver($p)), '-' => same-str(EVAL("v$t-").Str, "$t-")) };
law 'a * part is kept as a wildcard',               @parts, -> $p { same-str(EVAL("v{$p.join('.')}.*").Str, $p.join('.') ~ '.*') && EVAL("v{$p.join('.')}.*").whatever === True };

# ---- comparing ----
law 'cmp compares part by part as numbers, missing parts being zero', @two, -> $a, $b { same(ver($a) cmp ver($b), by-parts($a, $b)) };
law 'cmp is not string comparison: 1.10 is after 1.9', (1 .. 60).list, -> $n { (ver([1, $n + 9]) cmp ver([1, 9])) === More && (ver([$n + 9]) cmp ver([9, 5])) === More };
law 'cmp is antisymmetric and reflexive',           @two, -> $a, $b {
    (ver($a) cmp ver($a)) === Same && (ver($a) cmp ver($b)) === (ver($b) cmp ver($a)) eqv Same ?? True !! ((ver($a) cmp ver($b)) === Less) == ((ver($b) cmp ver($a)) === More) };
law 'trailing zeros do not matter to eqv, cmp and ~~', @parts, -> $p { my ($v, $z) = ver($p), ver([|$p, 0, 0]);
    ('eqv' => ?($v eqv $z), 'cmp' => ($v cmp $z) === Same, '~~' => ?($v ~~ $z) && ?($z ~~ $v), '==' => ?($v == $z)) };
law 'eqv holds exactly when the versions are the same up to trailing zeros', @two, -> $a, $b {
    ?(ver($a) eqv ver($b)) == (trimmed($a) eqv trimmed($b)) };
law '=== holds for the same version',               @two, -> $a, $b { (ver($a) === ver($a)) && ?(ver($a) === ver($b)) == ($a.join('.') eq $b.join('.')) };
law 'the comparison operators follow cmp',          @two, -> $a, $b { my ($v, $w) = ver($a), ver($b); my $c = $v cmp $w;
    ('<' => ?($v < $w) == ($c === Less), '>' => ?($v > $w) == ($c === More), '==' => ?($v == $w) == ($c === Same), '<=' => ?($v <= $w) == ($c !=== More),
     '<=>' => ($v <=> $w) === $c, 'before' => ?($v before $w) == ($c === Less)) };
law 'sorting versions orders them by cmp',          lists-of(@parts, :n(60), :max(6)), -> $l { my @s = $l.map({ ver($_) }).sort;
    [&&] (^(@s - 1)).map({ (@s[$_] cmp @s[$_ + 1]) !=== More }) };

# ---- matching ----
law 'a version matches itself and its own prefix',  @parts, -> $p { ?(ver($p) ~~ ver($p)) && ?(ver([|$p, 7]) ~~ ver($p)) };
law 'v ~~ w+ holds exactly when v, cut to the length of w, is not before w', @two, -> $a, $b { my $w = EVAL("v{$b.join('.')}+");
    ?(ver($a) ~~ $w) == (by-parts($a.head(+$b).List, $b) !=== Less) };
law 'v ~~ w- holds exactly when v, cut to the length of w, is not after w',  @two, -> $a, $b { my $w = EVAL("v{$b.join('.')}-");
    ?(ver($a) ~~ $w) == (by-parts($a.head(+$b).List, $b) !=== More) };
law 'v ~~ w.* holds when v starts with the parts of w', @two, -> $a, $b { my $w = EVAL("v{$b.join('.')}.*");
    ?(ver($a) ~~ $w) == ?(by-parts($a.head(+$b).List, $b) === Same) };
law 'v ~~ w compares only as many parts as w has',  @two, -> $a, $b { ?(ver($a) ~~ ver($b)) == ?(by-parts($a.head(+$b).List, $b) === Same) };

table 'versions', ('v1.2.3', 'v1.2.3+', 'v1.2.3-', 'v1.*.3', 'v1', 'v0', 'v1.0', 'v1.2.3.raku', 'v1.2+.raku', 'v1.*.raku', 'Version.new("")', 'Version.new("").gist', 'Version.new(*).gist',
    'Version.new("1.2a")', 'Version.new("1.2a").parts', 'Version.new("1.alpha.2").parts', 'Version.new("1-2_3").parts', 'Version.new("v1.2")', 'Version.new("1..2").parts', 'v1.2 cmp v1.2.0', 'v1.2 eqv v1.2.0',
    'v1.a', 'v1.2 ~~ v1', 'v1 ~~ v1.2', 'v1.2.3 ~~ v1.*', 'v1.2 cmp v1.2+', 'v1.2a cmp v1.2', 'Version.new("1.2a") cmp v1.2', 'Version.new("1.alpha") cmp Version.new("1.beta")', 'v6.c', 'v6.d cmp v6.c',
    'v6.e.PREVIEW', 'v1.2.3.parts', 'v01.02', 'Version.new(1.5)', 'Version.new(3)', 'Version.new("1.2.3").elems', 'v1.2.3 === v1.2.3', 'v1.2.0 === v1.2'),
    -> $s { EVAL $s };

done-laws;
