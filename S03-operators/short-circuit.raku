# Laws behind roast/S03-operators/short-circuit.t, andthen.t, notandthen.t, orelse.t, also.t, ternary.t, not.t and so.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Values of every kind of truth and definedness. Each is one object, so === can tell which came back.
my @v = 0, 1, 2, -1, '', 'a', '0', 0.0, 0e0, 1.5, True, False, Int, Str, Any, [], [0], {}, { a => 1 }, 'False', (1, 2), NaN;
my @vv  = pairs-of(@v, @v);
my @vvv = triples-of(@v, @v, @v);

law 'a && b is a when a is false, else b',  @vv, -> $a, $b { ($a && $b) === ($a ?? $b !! $a) };
law 'a || b is a when a is true, else b',   @vv, -> $a, $b { ($a || $b) === ($a ?? $a !! $b) };
law 'a // b is a when a is defined, else b', @vv, -> $a, $b { ($a // $b) === ($a.defined ?? $a !! $b) };
law 'a ^^ b is the true one of the two; Nil if both are; b if neither', @vv, -> $a, $b { ($a ^^ $b) === (?$a && ?$b ?? Nil !! $a ?? $a !! $b) };
law 'and, or and xor are &&, || and ^^',    @vv, -> $a, $b { (($a and $b) === ($a && $b)) && (($a or $b) === ($a || $b)) && (($a xor $b) === ($a ^^ $b)) };
law 'chains of && and || go left to right', @vvv, -> $a, $b, $c {
    ('&&' => ($a && $b && $c) === (!$a ?? $a !! !$b ?? $b !! $c), '||' => ($a || $b || $c) === ($a ?? $a !! $b ?? $b !! $c),
     '//' => ($a // $b // $c) === ($a.defined ?? $a !! $b.defined ?? $b !! $c), '&& binds tighter than ||' => ($a || $b && $c) === ($a || ($b && $c))) };
law 'a chain of ^^ gives the only true value, Nil if several, the last if none', @vvv, -> $a, $b, $c { my @t = ($a, $b, $c).grep(?*);
    ($a ^^ $b ^^ $c) === (@t == 1 ?? @t[0] !! @t > 1 ?? Nil !! $c) };
law 'the truth of && || ^^ is and, or, xor of the truths', @vv, -> $a, $b {
    same(?($a && $b), ?$a & ?$b ?? True !! False) && same(?($a || $b), ?(?$a + ?$b)) && same(?($a ^^ $b), ?$a != ?$b) };
law 'the right side is evaluated only when needed', @vv, -> $a, $b { my @seen;
    my $r1 = $a && do { @seen.push('&&'); $b }; my $r2 = $a || do { @seen.push('||'); $b }; my $r3 = $a // do { @seen.push('//'); $b };
    my $r4 = ($a and do { @seen.push('and'); $b }); my $r5 = ($a or do { @seen.push('or'); $b });
    alike(@seen.List, (('&&' if $a), ('||' unless $a), ('//' without $a), ('and' if $a), ('or' unless $a)).flat.List) };
law '^^ stops at the second true value',    @vvv, -> $a, $b, $c { my $n = 0; my $r = ($a ^^ $b ^^ do { $n++; $c }); equal($n, ?$a && ?$b ?? 0 !! 1) };
law 'De Morgan for truth values',           @vv, -> $a, $b { same(!($a && $b), !$a || !$b) && same(!($a || $b), !$a && !$b) };

# Assignment forms.
law '&&= ||= //= ^^= assign the result of the operator', @vv, -> $a, $b {
    my $p = $a; $p &&= $b; my $q = $a; $q ||= $b; my $r = $a; $r //= $b; my $s = $a; $s ^^= $b;
    ('&&=' => $p === ($a && $b), '||=' => $q === ($a || $b), '//=' => $r === ($a // $b), '^^=' => (?$a && ?$b ?? !$s.defined !! $s === ($a ^^ $b))) };
law '||= and //= do not evaluate the right side when they keep the left', @vv, -> $a, $b { my $n = 0; my $p = $a; $p ||= do { $n++; $b }; my $q = $a; $q //= do { $n += 10; $b };
    equal($n, ($a ?? 0 !! 1) + ($a.defined ?? 0 !! 10)) };

# andthen, orelse, notandthen.
law 'a andthen b is b when a is defined, else Empty', @vv, -> $a, $b { ($a andthen $b) === ($a.defined ?? $b !! Empty) };
law 'a orelse b is a when a is defined, else b', @vv, -> $a, $b { ($a orelse $b) === ($a.defined ?? $a !! $b) };
law 'a notandthen b is b when a is undefined, else Empty', @vv, -> $a, $b { ($a notandthen $b) === ($a.defined ?? Empty !! $b) };
law 'andthen and orelse set the topic to the left side', @v, -> $a { my $seen;
    my $r = ($a andthen do { $seen := $_; 1 }); my $t; my $s = ($a orelse do { $t := $_; 1 });
    ($a.defined ?? $seen === $a !! !$seen.defined) && ($a.defined ?? !$t.defined !! $t === $a) };
law 'andthen chains stop at the first undefined value', @vvv, -> $a, $b, $c { ($a andthen $b andthen $c) === ($a.defined && $b.defined ?? $c !! Empty) };
law 'orelse chains give the first defined value', @vvv, -> $a, $b, $c { ($a orelse $b orelse $c) === ($a.defined ?? $a !! $b.defined ?? $b !! $c) };

# The ternary.
law 'a ?? b !! c is b or c by the truth of a', @vvv, -> $a, $b, $c { my $n = 0; my $r = $a ?? do { $n += 1; $b } !! do { $n += 10; $c };
    $r === ($a.Bool ?? $b !! $c) && $n == ($a ?? 1 !! 10) };
law 'ternaries nest to the right',           @vvv, -> $a, $b, $c { ($a ?? 1 !! $b ?? 2 !! $c ?? 3 !! 4) == ($a ?? 1 !! ($b ?? 2 !! ($c ?? 3 !! 4))) };

# Negation and truth.
law '! and not negate; ? and so give the truth', @v, -> $a {
    ('!' => same(!$a, $a.Bool ?? False !! True), 'not' => same((not $a), !$a), '?' => same(?$a, $a.Bool), 'so' => same((so $a), ?$a),
     '!!' => same(!!$a, ?$a), 'methods' => same($a.not, !$a) && same($a.so, ?$a)) };
law 'a number is true unless it is zero',    (flat (-3 .. 3), (-1.5, 0.0, 0.5, 0e0, -0e0, 2e0, NaN, Inf, -Inf, 0/5, 10**30)), -> $x { same(?$x, $x != 0) && same(!$x, $x == 0) };
law 'a string is true unless empty; a list or hash, unless it has no elements', (0 .. 4).list, -> $n { my @l = 0 xx $n; my %h = (^$n).map({ $_ => 0 });
    same(?('0' x $n), $n > 0) && same(?@l, $n > 0) && same(?%h, $n > 0) && same(?@l.List, $n > 0) && same(?(' ' x $n), $n > 0) };
law 'S& keeps both sides, as & does',        @vv, -> $a, $b { same(?($a S& $b), ?($a & $b)) };

law 'a match against matchers joined by S& asks them from left to right, up to the first that fails', (2, 3, 4).map({ |((True, False) xx $_).reduce({ ($^a.list X $^b.list).map({ .flat.List }).List }) }).List, -> $l { my @ran; my &of = -> $i { -> $x { @ran.push($i); $l[$i] } };
    my ($a, $b, $c, $d) = of(0), of(1), of(2), of(3); my $m = do given $l.elems { when 2 { $a S& $b }; when 3 { $a S& $b S& $c }; when 4 { $a S& $b S& $c S& $d } }; my $r = ?('a' ~~ $m);
    ('answer' => $r === so($l.all), 'who ran' => alike(@ran.List, (0 .. ($l.first(!*, :k) // $l.end)).List)) };
law 'a value before the S& that does not match leaves the block after it alone', <a b c>, -> $s { my $ran = 0; my $r = ?($s ~~ 'b' S& { $ran++; True }); $r === ($s eq 'b') && $ran == ($s eq 'b' ?? 1 !! 0) };

done-laws;
