# Laws behind roast/S02-types/bool.t and parsing-bool.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @bools  = True, False;
my @values = flat ints(:n(30)), rats(:n(20)), nums(:n(20)), NaN, strings(:n(30)), '0', '0.0', 'False', ' ', (), (0,), [], [0], {}, { a => 0 }, Any, Int, Str, Nil, True, False, 0+0i, 1i, set(), set(0);
my @b2 = (@bools X @bools).map(*.List);
my @b3 = (@bools X @bools X @bools).map(*.List);

law 'Bool has two values, and they are Ints 1 and 0', @bools, -> $b { $b ~~ Bool && $b ~~ Int && equal(+$b, $b ?? 1 !! 0) && $b.Int === ($b ?? 1 !! 0) && same-str(~$b, $b ?? 'True' !! 'False') };
law '?x, so x, x.Bool, x.so and Bool(x) agree',    @values, -> $x { my $b = ?$x; $b ~~ Bool:D && $b === (so $x) && $b === $x.Bool && $b === $x.so && $b === Bool($x) && $b === !!$x };
law '!x, not x and x.not are the opposite of ?x',  @values, -> $x { (!$x) === !?$x && (not $x) === (!$x) && $x.not === (!$x) && (!$x) ~~ Bool:D };
law 'truth of numbers: zero is false',             (flat ints(:n(40)), rats(:n(40)), finite-nums(:n(40))), -> $x { ?$x === ($x != 0) };
law 'truth of strings: only the empty one is false', strings, -> $s { ?$s === ($s.chars > 0) };
law 'truth of lists and hashes: having elements',  int-lists(:n(60)), -> $l { my %h = $l.map({ $_ => 1 }); ?$l === ($l.elems > 0) && ?%h === (%h.elems > 0) && ?$l.List === ?$l };
law 'a type object is false, and so is Nil',       (Int, Str, Any, Mu, Bool, Num, Array, Hash, Nil), -> \t { !t && !t.defined };
law 'NaN and the infinities are true',             (NaN, Inf, -Inf), -> $x { ?$x };
law '&&, || and ^^ return an operand, // the first defined', pairs-of(@values, @values, :n(300)), -> $a, $b {
    ('&&' => ($a && $b) === ($a ?? $b !! $a) || is-nan($a && $b), '||' => ($a || $b) === ($a ?? $a !! $b) || is-nan($a || $b),
     '//' => ($a // $b) === ($a.defined ?? $a !! $b) || is-nan($a // $b), 'and' => ?($a and $b) === (?$a && ?$b), 'or' => ?($a or $b) === (?$a || ?$b),
     '^^' => ?($a ^^ $b) === (?$a != ?$b), 'xor' => ?($a xor $b) === (?$a != ?$b)) };
law '&& and || do not evaluate what they do not need', @values, -> $a { my $n = 0; my $r = $a && $n++; my $s = $a || $n++; equal($n, 1) };
law 'De Morgan and double negation',               @b2, -> $a, $b { (!($a && $b)) === (!$a || !$b) && (!($a || $b)) === (!$a && !$b) && (!!$a) === $a };
law 'and, or are associative; and distributes over or', @b3, -> $a, $b, $c {
    (($a && $b) && $c) === ($a && ($b && $c)) && (($a || $b) || $c) === ($a || ($b || $c)) && ($a && ($b || $c)) === (($a && $b) || ($a && $c)) };
law '?&, ?| and ?^ are the Bool operators',        pairs-of(@values, @values, :n(300)), -> $a, $b {
    ($a ?& $b) === (?$a && ?$b) && ($a ?| $b) === (?$a || ?$b) && ($a ?^ $b) === (?$a != ?$b) && ($a ?& $b) ~~ Bool };
law 'the Bool operators are commutative',          @b2, -> $a, $b { ($a ?& $b) === ($b ?& $a) && ($a ?| $b) === ($b ?| $a) && ($a ?^ $b) === ($b ?^ $a) };
law 'succ and pred stop at the ends; ++ and --',   @bools, -> $b { my $x = $b; $x++; my $y = $b; $y--;
    $b.succ === True && $b.pred === False && $x === True && $y === False };
law 'Bool is an enum: keys, values, coercion from Int', @bools, -> $b { Bool.enums.keys.sort eqv <False True>.sort && Bool(+$b) === $b && Bool::{$b.key} === $b && same-str($b.key, ~$b)
    && equal($b.value, +$b) && Bool.^enum_value_list.elems == 2 };
law 'Bool.raku and gist; EVAL of them',            @bools, -> $b { use MONKEY-SEE-NO-EVAL; same-str($b.raku, 'Bool::' ~ $b) && same-str($b.gist, ~$b) && EVAL($b.raku) === $b && EVAL(~$b) === $b };
law 'Bools compare and sort as 0 and 1',           @b2, -> $a, $b { ($a < $b) === (+$a < +$b) && ($a <=> $b) === (+$a <=> +$b) && ($a cmp $b) === (+$a cmp +$b) && ($a == $b) === ($a === $b) };
law 'arithmetic on Bools is arithmetic on 0 and 1', @b2, -> $a, $b { same($a + $b, +$a + +$b) && same($a * $b, +$a * +$b) && same(-$a, -+$a) };
law 'Bool.pick and roll give a Bool; pick(*) gives both', (^20).list, -> $ { Bool.pick ~~ Bool:D && Bool.roll ~~ Bool:D && Bool.pick(*).sort eqv (False, True).Seq && Bool.roll(3).elems == 3 };
law 'True and False are terms, not calls: they parse before anything', [1], -> $ { use MONKEY-SEE-NO-EVAL;
    EVAL('True && False') === False && EVAL('True or die') === True && EVAL('(True, False)').elems == 2 && EVAL('False ?? 1 !! 2') == 2 && EVAL('True.Int') == 1
    && EVAL('Bool::True') === True && EVAL('!True') === False && EVAL('True.not') === False };
law 'a Bool smart-matches by itself: anything ~~ True', @values, -> $x { ($x ~~ True) === True && ($x ~~ False) === False };
law 'if, unless, ?? !! and while follow ?x',       @values, -> $x { my $if = 0; if $x { $if = 1 }; my $unless = 0; unless $x { $unless = 1 }; my $w = 0; while $x { $w = 1; last };
    equal($if, +?$x) && equal($unless, +!$x) && equal($w, +?$x) && equal($x ?? 1 !! 0, +?$x) };
law 'a class decides its truth with a Bool method', @bools, -> $b { my class Answer { has $.b; method Bool { $!b } }; my $o = Answer.new(:$b); ?$o === $b && (!$o) === !$b && ($o ?? 1 !! 0) == +$b };

table 'truth', @values, -> $x { ?$x };

done-laws;
