# Laws behind roast/S02-types/version.t and version-stress.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Numeric versions as lists of parts, and versions with letters in them.
my @parts = flat ((0,), (1,), (1, 0), (1, 0, 0), (1, 2), (1, 2, 0), (1, 2, 1), (1, 10), (2,), (12, 3, 4), (6,)).map(*.item),
    (^140).map({ (^(1 + rnd(4))).map({ rnd(3) ?? rnd(4) !! rnd(30) }).eager.List.item });
my @alpha = <1.2.0.999 1.2.1_01 1.2.1_2 1.2.1_003 1.2.1a1 1.2.1.alpha1 1.2.1b1 1.2.1.beta1 1.2.1.gamma 1.2.1 1.2 1.2.a 1.a 1 0 2.0 1.2.1alpha1.0 1.0.0 6.c 6.d 6.e.PREVIEW>;
sub ver($p) { Version.new($p.join('.')) }
sub strip($p) { my @p = $p.list; @p.pop while @p && @p[*-1] == 0; @p.List }
my @vs    = flat @parts.map({ ver($_) }), @alpha.map({ Version.new($_) });
my @p2    = pairs-of(@parts, @parts, :n(400));
my @v2    = pairs-of(@vs, @vs, :n(400));
my @v3    = triples-of(@vs, @vs, @vs, :n(500));

law 'a version made of numbers has those parts',      @parts, -> $p { my $v = ver($p); $v ~~ Version && alike($v.parts.List, $p.List) && same-str(~$v, $p.join('.')) && !$v.plus && !$v.whatever };
law 'a v-literal is Version.new of its text',          @parts, -> $p { my $text = $p.join('.'); alike(EVAL("v$text"), Version.new($text)) && (EVAL("v$text") cmp Version.new($text)) === Same };
law 'Version.raku, Str and gist round trip',           @vs,    -> $v { alike(EVAL($v.raku), $v) && alike(Version.new(~$v), $v) && same-str($v.gist, 'v' ~ $v) };
law 'the gist of a numeric version is its literal',      @parts, -> $p { alike(EVAL(ver($p).gist), ver($p)) };
law 'numeric versions compare part by part, missing parts as 0', @p2, -> $a, $b { my @x = $a.list; my @y = $b.list; @x.push(0) while @x < @y; @y.push(0) while @y < @x;
    my $want = (@x Z<=> @y).first(* != Same) // Same; (ver($a) cmp ver($b)) === $want };
law 'trailing zeros do not matter to cmp and ==',     @parts, -> $p { (ver($p) cmp ver((|$p, 0, 0))) === Same && (ver($p) == ver((|$p, 0))) && (ver($p) cmp ver(strip($p) || (0,))) === Same };
law 'a longer version with a non-zero part is newer', pairs-of(@parts, (1 .. 9).list), -> $p, $k { (ver((|$p, $k)) cmp ver($p)) === More && (ver($p) cmp ver((|$p, 0, $k))) === Less };
law 'cmp is antisymmetric',                            @v2, -> $a, $b { my %flip = Less => More, More => Less, Same => Same; ($a cmp $b) === %flip{$b cmp $a} && ($a cmp $a) === Same };
law 'cmp is transitive',                               @v3, -> $a, $b, $c { my @s = ($a, $b, $c).sort; (@s[0] cmp @s[1]) !=== More && (@s[1] cmp @s[2]) !=== More && (@s[0] cmp @s[2]) !=== More
    && (!(($a cmp $b) === Less && ($b cmp $c) === Less) || ($a cmp $c) === Less) && (!(($a cmp $b) === Same && ($b cmp $c) === Same) || ($a cmp $c) === Same) };
law 'the comparison operators all follow cmp',         @v2, -> $a, $b { my $o = $a cmp $b;
    ('<=>' => ($a <=> $b) === $o, '==' => ($a == $b) === ($o === Same), '!=' => ($a != $b) === ($o !=== Same), '<' => ($a < $b) === ($o === Less), '>' => ($a > $b) === ($o === More),
     '<=' => ($a <= $b) === ($o !=== More), '>=' => ($a >= $b) === ($o !=== Less), 'before' => ($a before $b) === ($o === Less), 'after' => ($a after $b) === ($o === More)) };
law 'sort puts versions in cmp order, whatever order they came in', lists-of(@vs, :n(80)), -> $l { my @s = $l.sort; my @r = $l.reverse.sort;
    so((^(@s - 1)).map({ (@s[$_] cmp @s[$_ + 1]) !=== More }).all) && so((@s Z @r).map(-> ($x, $y) { ($x cmp $y) === Same }).all) && equal(@s.elems, $l.elems)
    && (!@s || ($l.min cmp @s[0]) === Same && ($l.max cmp @s[*-1]) === Same) };
law '=== is sameness of parts; eqv and == forgive trailing zeros', (flat @p2, @parts.map({ ($_, (|$_, 0).List).item }), @parts.map({ ((|$_, 0, 0).List, $_).item })), -> $a, $b {
    ('===' => (ver($a) === ver($b)) === ($a.List eqv $b.List), 'WHICH' => (ver($a).WHICH eq ver($b).WHICH) === ($a.List eqv $b.List),
     'eqv' => (ver($a) eqv ver($b)) === (strip($a) eqv strip($b)), '==' => (ver($a) == ver($b)) === (strip($a) eqv strip($b))) };
law 'the spellings S03 calls the same are the same',  (<1.2.1alpha1.0 1.2.1alpha1 1.2.1.alpha1 1.2.1alpha.1 1.2.1.alpha.1 1.2-1+alpha/1> X <1.2.1alpha1.0 1.2.1alpha1 1.2.1.alpha1 1.2.1alpha.1 1.2.1.alpha.1>).map(*.List),
    -> $a, $b { (Version.new($a) cmp Version.new($b)) === Same };
law 'leading zeros and separators do not matter',     @parts, -> $p { (Version.new($p.map({ '00' ~ $_ }).join('.')) cmp ver($p)) === Same && (Version.new($p.join('-')) cmp ver($p)) === Same && (Version.new($p.join('/')) cmp ver($p)) === Same };
law 'S03\'s sorted list is strictly increasing, every pair of it', (^13 X ^13).grep({ .[0] < .[1] }).map(*.List), -> $i, $j {
    my @sorted = <1.2.0.999 1.2.1_01 1.2.1_2 1.2.1_003 1.2.1a1 1.2.1.alpha1 1.2.1b1 1.2.1.beta1 1.2.1.gamma 1.2.1α1 1.2.1β1 1.2.1γ 1.2.1>;
    (Version.new(@sorted[$i]) cmp Version.new(@sorted[$j])) === Less && (Version.new(@sorted[$j]) cmp Version.new(@sorted[$i])) === More };
law 'a version with a + accepts itself and anything newer', @p2, -> $a, $b { my $plus = Version.new($a.join('.') ~ '+');
    $plus.plus && (ver($b) ~~ $plus) === ((ver($b) cmp ver($a)) !=== Less) && same-str(~$plus, $a.join('.') ~ '+') };
law 'a version with a * part accepts any value there', triples-of(@parts, (0 .. 30).list, (0 .. 30).list), -> $p, $x, $y { my $star = Version.new((|$p, '*').join('.'));
    $star.whatever && (ver((|$p, $x)) ~~ $star) && (ver((|$p, $x, $y)) ~~ $star) && (Version.new('*') ~~ Version) && (ver($p) ~~ Version.new('*')) };
law 'a version smart-matches one that it starts',     @p2, -> $a, $b { (ver((|$a, |$b)) ~~ ver($a)) && (ver($a) ~~ ver($a)) && ((ver($a) ~~ ver($b)) === (ver($b).parts.elems <= ver($a).parts.elems && ver($a).parts[^ver($b).parts.elems].List eqv ver($b).parts.List)
    || (ver($a) cmp ver($b)) === Same) };
law 'the language versions are in order',             [1], -> $ { v6.c < v6.d && v6.d < v6.e && v6 ~~ Version && (v6.c cmp v2) === More && (v6.d ~~ v6) && Version.new('6') > v2 && (v1.2.3).parts.elems == 3 && v12.3.4 == Version.new('12.3.4')
    && $*RAKU.version ~~ Version && $*RAKU.compiler.version ~~ Version };
law 'a Version is a value: usable as a hash key and in a Set', @p2, -> $a, $b { my %h{Version}; %h{ver($a)} = 1; %h{ver($b)} = 2; equal(%h.elems, $a.List eqv $b.List ?? 1 !! 2) && equal(set(ver($a), ver($a)).elems, 1) };

table 'version-parts', (flat @alpha, '1.2-1+alpha/1', '1.2.1._.1', '001.0002', '', '1..2', '1.*', '1.2+', '*', 'abc', '1a2b', 'α1'), -> $s { my $v = Version.new($s); $v.parts.raku ~ ' ' ~ $v.plus ~ ' ' ~ $v };

# Programs that begin with the version of the language, written with and without the dot.
law 'use v6c is use v6.c: the program runs and says nothing of it', <v6c v6.c v6.d v6>, -> $v { my $p = run $*EXECUTABLE, '-e', "use $v; print \"OK\";", :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    ('output' => same-str($out, 'OK'), 'errors' => same-str($err, ''), 'exit' => equal($p.exitcode, 0)) };

done-laws;
