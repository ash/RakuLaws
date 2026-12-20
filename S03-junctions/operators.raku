# Laws behind roast/S03-junctions/boolean-context.t, misc.t, autothreading.t and associative.t:
# the operators | & ^ as written in a program, next to the functions and methods, on the values Roast uses.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub holds($kind, $hits, $n) { $kind eq 'any' ?? $hits > 0 !! $kind eq 'all' ?? $hits == $n !! $kind eq 'one' ?? $hits == 1 !! $hits == 0 }
sub junction($kind, @v) { $kind eq 'any' ?? any(@v) !! $kind eq 'all' ?? all(@v) !! $kind eq 'one' ?? one(@v) !! none(@v) }
sub values-of(Mu $j) { my @v; (-> Any $v { @v.push: $v })($j); @v }
sub cross(*@lists) { my @c = ((),); for @lists -> $l { @c = @c.map(-> $c { |$l.map(-> $v { (|$c, $v) }) }) }; @c.List }
my @digit = 0, 1, 2, 3, 4;
my @three = cross((1, 2, 3).item, (1, 2, 3, 5).item, (1, 3, 4).item);

# Truth. What is true is written down beside each value, not computed.
my @truths = (0, False), (1, True), (-1, True), (2, True), ('', False), ('a', True), (True, True), (False, False);
law 'a | b, a & b and a ^ b in boolean context, with an undefined Mu on either side too', cross((|@truths, 'undef').item, (|@truths, 'undef').item), -> $x, $y { my Mu $a = $x ~~ Str ?? Mu !! $x[0]; my Mu $b = $y ~~ Str ?? Mu !! $y[0]; my $p = $x ~~ Str ?? False !! $x[1]; my $q = $y ~~ Str ?? False !! $y[1]; my $n = +$p + $q;
    ('?' => same(?($a | $b), $n > 0) && same(?($a & $b), $n == 2) && same(?($a ^ $b), $n == 1), '!' => same(!($a | $b), $n == 0) && same(!($a & $b), $n < 2) && same(!($a ^ $b), $n != 1), 'so, not' => same((so $a | $b), $n > 0) && same((not $a & $b), $n < 2),
     'functions' => same(?any($a, $b), $n > 0) && same(?all($a, $b), $n == 2) && same(!one($a, $b), $n != 1) && same(?none($a, $b), $n == 0), '&& and ||' => same(?($a & $b), ?($a && $b)) && same(?($a | $b), ?($a || $b)) && !(?($a & $b) != ?($a && $b))) };
law 'a range as the only argument gives its elements', cross((-1 .. 2).item, (0 .. 3).item), -> $a, $b { my $n = +($a .. $b).list.grep(* != 0); my $all = +($a .. $b).list; same(?any($a .. $b), $n > 0) && same(!one($a .. $b), $n != 1) && same(?all($a .. $b), $n == $all) && same(?none($a .. $b), $n == 0) };
law 'what ? ! so and not make of a junction is a Bool that compares and is no junction', cross((True, False).item, (True, False).item), -> $a, $b { my $want = $a && $b;
    ('?' => same((?($a & $b)) == $want, True) && same(?($a & $b) !~~ Junction, True), '!' => same((!($a & $b)) == !$want, True) && same(!($a & $b) !~~ Junction, True), 'so' => same(so($a & $b) == $want, $want == so($want)) && same((so $a & $b) !~~ Junction, True), 'not' => same((not $a & $b), !$want) && same((not $a & $b) !~~ Junction, True)) };
law 'an undefined Mu is false and not defined', [1], -> $ { my Mu $undef = Mu; same(!$undef, True) && same(?$undef, False) && same((defined $undef), False) && same($undef.defined, False) };

# Comparisons with the operators in their place, as in the condition of an if.
law 'a | b | c and a & b & c in the condition of an if, next to every comparison', cross(@three.map(*.item).List.item, (0, 1, 2, 3, 4, 5, 10).item), -> $t, $x { my ($a, $b, $c) = $t.list; my &is = -> $got, $want { same($got, $want ?? 1 !! 0) };
    ('| ==' => is((do if $a | $b | $c == $x { 1 } else { 0 }), $a == $x || $b == $x || $c == $x), '& ==' => is((do if $a & $b & $c == $x { 1 } else { 0 }), $a == $x && $b == $x && $c == $x), '& <=' => is((do if $a & $b & $c <= $x { 1 } else { 0 }), $a <= $x && $b <= $x && $c <= $x), '< |' => is((do if $x < $a | $b | $c { 1 } else { 0 }), $x < $a || $x < $b || $x < $c),
     '& !=' => is((do if $a & $b & $c != $x { 1 } else { 0 }), !($a == $x && $b == $x && $c == $x)), 'ne |' => is((do if $x ne $a | $b | $c { 1 } else { 0 }), !($a == $x || $b == $x || $c == $x)), '& <= |' => is((do if $a & $b & $c <= $x | 2 { 1 } else { 0 }), ($a, $b, $c).map({ $_ <= $x || $_ <= 2 }).grep(!*).elems == 0),
     '== |' => is((do if $x == $a | $b | $c { 1 } else { 0 }), $a == $x || $b == $x || $c == $x), 'unless' => same((do { my $n = ''; unless $x == any($a, $b, $c) { $n = 'bad' }; $n }), $a == $x || $b == $x || $c == $x ?? '' !! 'bad')) };
law 'a roll is one of 1 .. 6, or it is not', (-1 .. 9).list, -> $roll { my $note = ''; unless $roll == any(1 .. 6) { $note = 'Invalid roll' }; my $low = ''; if $roll == 1|2|3 { $low = 'Low roll' }; same-str($note, 1 <= $roll <= 6 ?? '' !! 'Invalid roll') && same-str($low, 1 <= $roll <= 3 ?? 'Low roll' !! '') };
law 'when with a | b | c, and the next when', (-1 .. 7).list, -> $v { my @in; given $v { when 0 | 1 | 2 { @in.push: 'low' }; when 3 | 4 | 5 { @in.push: 'high' }; default { @in.push: 'none' } }; alike(@in, [0 <= $v <= 2 ?? 'low' !! 3 <= $v <= 5 ?? 'high' !! 'none']) };
law 'junctions on both sides of ==: $x & $y == -1 | 0 | 1', cross((-4 .. 4).item, (-4 .. 4).item), -> $x, $y { my $in = -> $v { $v == -1 || $v == 0 || $v == 1 }; my $c = 0; if $x & $y == -1 | 0 | 1 { $c++ }; equal($c, $in($x) && $in($y) ?? 1 !! 0) };
law '| and & are tighter than ==', cross(@digit.item, @digit.item, (0, 1, 2).item, (0, 1, 2).item), -> $a, $b, $c, $d { same(?($a|$b == $c&$d), ($a == $c || $b == $c) && ($a == $d || $b == $d)) && same(?($a&$b == $c|$d), ($a == $c || $a == $d) && ($b == $c || $b == $d)) };
law 'an operator of one\'s own in the place of | or & gets the whole chain in one call', (2 .. 5).list, -> $x { my $foo = 0; my @sizes; sub infix:<|>(*@a) { $foo++; @sizes.push(+@a); any(|@a) }; sub infix:<&>(*@a) { $foo++; @sizes.push(+@a); all(|@a) };
    my $r = do if 1 | 2 | 3 | 4 == $x { 1 } else { 0 }; my $one = $foo; my $s = do if 1 & 2 & 3 & 4 == $x { 0 } else { 1 }; ('|' => equal($r, $x == 5 ?? 0 !! 1) && equal($one, 1), '&' => equal($s, 1) && equal($foo, 2), 'arguments' => alike(@sizes, [4, 4])) };

# Strings: every choice of three from '', a, b and c, and a fourth to compare with.
my @abc = '', 'a', 'b', 'c';
law 'eq and ne with |, & and ^ of three strings, the junction on the right, in a variable or made by a function', cross(@abc.item, @abc.item, @abc.item, @abc.item), -> $s, $a, $b, $c { my $n = ($a, $b, $c).map({ $_ eq $s ?? 1 !! 0 }).sum; my Mu $any = $b | $c | $a; my Mu $all = $a & $b & $c; my Mu $one = $b ^ $c ^ $a;
    ('operators' => same(?($s eq ($a & $b & $c)), $n == 3) && same(?($s eq ($b | $c | $a)), $n > 0) && same(?($s eq ($b ^ $c ^ $a)), $n == 1), 'functions' => same(?($s eq all($a, $b, $c)), $n == 3) && same(?($s eq any($b, $c, $a)), $n > 0) && same(?($s eq one($b, $c, $a)), $n == 1),
     'variables' => same(?($s eq $all), $n == 3) && same(?($s eq $any), $n > 0) && same(?($s eq $one), $n == 1), 'ne' => same(?($s ne ($b ^ $c ^ $a)), $n != 1) && same(?($s ne $one), $n != 1) && same(?($s ne $any), $n == 0)) };
law 'a junction of three strings eq a junction of three strings', cross(@abc.item, @abc.item, @abc.item), -> $a, $b, $c { my $all-in = ('a', 'b', 'c').map({ $_ eq $a || $_ eq $b || $_ eq $c }).grep(!*).elems == 0; my $each = ($a, $b, $c).map({ $_ eq 'a' || $_ eq 'b' || $_ eq 'c' }).grep(!*).elems == 0;
    ('| eq &' => same(?(('a' | 'b' | 'c') eq ($a & $b & $c)), $each), '& eq |' => same(?(('a' & 'b' & 'c') eq ($a | $b | $c)), $all-in), 'mixed' => same(?(($a & 'b' & 'c') eq ('a' | $b | $c)), ($a, 'b', 'c').map({ $_ eq 'a' || $_ eq $b || $_ eq $c }).grep(!*).elems == 0)
        && same(?(($a & 'b' & $c) eq ('a' | $b | 'c')), ($a, 'b', $c).map({ $_ eq 'a' || $_ eq $b || $_ eq 'c' }).grep(!*).elems == 0)) };

# The methods, against a list.
law '.any .all .one .none of a list and of an array, on the right of <, == and the rest', cross(((6, 7, 8), (6, 6, 7), (5,), (9, 7)).item, (4 .. 10).item), -> $l, $x { my @a = $l.list; my $less = +$l.grep({ $x < $_ }); my $same = +$l.grep({ $x == $_ }); my $n = +$l;
    <any all one none>.map(-> $k { $k => same(?($x < $l.list."$k"()), holds($k, $less, $n)) && same(?($x < @a."$k"()), holds($k, $less, $n)) && same(?($x == $l.list."$k"()), holds($k, $same, $n)) && same(?($x == @a."$k"()), holds($k, $same, $n)) }).List };

# What the operators make: the values, however they are grouped.
law '(a|b)|c, a|(b|c), and the same with &, any and all, hold the three values', cross((1, 4, 2).item, (2, 5).item, (3, 1).item), -> $a, $b, $c { my $want = ~($a, $b, $c).sort; my &jv = -> Mu $j { values-of($j).sort.join(' ') };
    ('|' => same-str(jv(($a|$b)|$c), $want) && same-str(jv($a|($b|$c)), $want), '&' => same-str(jv(($a&$b)&$c), $want) && same-str(jv($a&($b&$c)), $want), 'any' => same-str(jv(any(any($a, $b), $c)), $want) && same-str(jv(any($a, any($b, $c))), $want), 'all' => same-str(jv(all(all($a, $b), $c)), $want) && same-str(jv(all($a, all($b, $c))), $want)) };

# Threading: the junction that comes out, part by part.
law 'prefix and infix operators give the junction of the results', cross((1, 2, 3).item, (2, 5).item, (3, 4).item), -> $a, $b, $x { my Mu $j = [1, 2] | 5; my Mu $k = [$a, $b, $x] | 7;
    ('+ of lists' => same(?(+$j == 5), True) && same(?(+$j == 2), True) && same(!(+$j == 3), True) && same-str((+$k).raku, 'any(3, 7)'), '+' => same-str((($a|$b|$x) + 4).raku, "any({$a + 4}, {$b + 4}, {$x + 4})"), '+ of two' => same-str((($a|$b) + ($x&4)).raku, "all(any({$a + $x}, {$b + $x}), any({$a + 4}, {$b + 4}))")) };
sub tp($a, $b, $c) { "$a $b $c" }
law 'an all is threaded before an any, whichever comes first', cross(<dog foo>.item, (1, 2).item, (10, 0).item), -> $w, $n, $m { my $r1 = tp($w, $n|7, $m&20).raku; my $r2 = tp($w&"bar", $n|7, $m).raku; my $r3 = (all("a", "b", $w) ~ any("d", "e")).raku; my $r4 = (any("a", "b", $w) ~ all("d", "e")).raku;
    my $q1 = tp($w, 1|2, 10&20).raku; my $q2 = tp("foo"&"bar", 1|2, $m).raku;
    ('as in Roast' => same-str($q1, "all(any(\"$w 1 10\", \"$w 2 10\"), any(\"$w 1 20\", \"$w 2 20\"))") && same-str($q2, "all(any(\"foo 1 $m\", \"foo 2 $m\"), any(\"bar 1 $m\", \"bar 2 $m\"))"), 'any, all' => same-str($r1, "all(any(\"$w $n $m\", \"$w 7 $m\"), any(\"$w $n 20\", \"$w 7 20\"))"), 'all, any' => same-str($r2, "all(any(\"$w $n $m\", \"$w 7 $m\"), any(\"bar $n $m\", \"bar 7 $m\"))"),
     'all ~ any' => same-str($r3, "all(any(\"ad\", \"ae\"), any(\"bd\", \"be\"), any(\"{$w}d\", \"{$w}e\"))"), 'any ~ all' => same-str($r4, "all(any(\"ad\", \"ae\"), any(\"bd\", \"be\"), any(\"{$w}d\", \"{$w}e\"))")) };
law 'a sub with junctions for two of three arguments is called once for each pair', (('camel', 0, 2), ('abcdef', 1, 2), ('wording', 2, 1)).map(*.item).List, -> ($s, $from, $n) { my $c = 0; my @got; my sub my_substr($str, $i, $j) { $c++; my @c = split("", $str, :skip-empty); @got.push: join("", @c[$i .. ($i + $j - 1)]) }; my Mu $j = my_substr($s, $from | $from + 1, $n & $n + 1);
    my $by-hand = $s.comb[$from ..^ $from + $n].join; equal($c, 4) && same(@got.grep($by-hand).elems > 0, True) && same-str(substr($s, $from, $n), $by-hand) && same-str(substr("abcd", 1, 2), "bc") && same-str(substr("camel", 0, 2), "ca") };
law 'an array or a hash subscripted by a junction', cross(((), (0, 1), (1, 1, 1), (0, 1, 2), (0, 0, 0, 1), (5, 0, 0, 0)).map(*.item).List.item), -> $l { my @foo = $l.list; my $hits = (1, 2, 3).grep({ $_ < $l && $l[$_] != 0 }).elems; my $got = ''; $got ~= 'y' if try { @foo[any(1, 2, 3)] }; my Mu $junc = 0|1|2; my @a = 0, 1, 2; my @w = "foo", "foot"; my @v = "foo", "boot"; my %h = "0" => "foo", "1" => "foot";
    ('in an if' => same-str($got, $hits ?? 'y' !! ''), 'index == index' => same(?(@a[$junc] == $junc), True) && same(?(@a[$junc] == 7), False), 'regex' => same(?(@w[all(0,1)] ~~ /^foo/), True) && same(?(@v[all(0,1)] ~~ /^foo/), False) && same(?(%h{all(0,1)} ~~ /^foo/), True) && same(?(%h{all(0,1)} ~~ /^foot/), False)) };

# The type, and junctions of types.
law 'any(..), an empty one and a variable: the type is Junction', cross((6, 'a', Any).item, (7, 'b').item), -> $a, $b { my Mu $j = $a|$b; my Mu $k = $j;
    ('~~' => any($a, $b) ~~ Junction && same(any($a, $b).WHAT === Junction, True), 'isa' => same(any($a, $b).isa(Junction), True), 'gist' => same-str(any($a, $b).WHAT.gist, '(Junction)') && same-str(Junction.gist, '(Junction)') && same-str(WHAT($j).gist, '(Junction)') && same-str(WHAT($k).gist, '(Junction)'),
     'WHAT' => same((WHAT any()) ~~ Junction, True) && same(any().WHAT ~~ Junction, True) && same((WHAT any($a, $b)) ~~ Junction, True) && same(any($a, $b).WHAT ~~ Junction, True) && any().WHAT === Junction) };
law 'a value ~~ a junction of types', (({ a => 1 }), [1], (1, 2), 42, 'a', %(b => 2)).map({ $_.item }).List, -> $v { same(?($v ~~ List|Hash), $v.^name eq 'List' | 'Hash' | 'Array' ?? True !! False) && same(?($v ~~ Int|Str), $v.^name eq 'Int' | 'Str' ?? True !! False) && same(?($v ~~ Cool & Positional), $v.^name eq 'List' | 'Array' ?? True !! False) && same(?({ a => 1 } ~~ List|Hash), True) && same(?(Mu & Mu ~~ Mu), True) };
law 'the type object Junction is not threaded over: no candidate, or the wrong type', [1], -> $ { throws-a({ EVAL 'multi sub foo($) { }; foo(Junction)' }, X::Multi::NoMatch) && throws-a({ EVAL 'sub foo($) { }; foo(Junction)' }, X::TypeCheck::Binding) };
law 'for over a junction runs once, in try and in a sub, and the sub goes on', cross((1, 2).item, (2, 3).item), -> $a, $b { my $n = 0; my $ok = False; { try { for any($a, $b) -> $x { $n++ } }; $ok = !$!.defined; CATCH { default { $ok = False } } }; my sub in-sub { for any($a, $b) -> $x { $n++ }; return 'happiness' }; $ok && same-str(in-sub(), 'happiness') && equal($n, 2) };
law 'Junction.new of an empty array, untouched or asked for its size', <all none any one>, -> $k { my @a; my @b; $ = +@a; same-str(Junction.new($k, @a).raku, "$k\()") && same-str(Junction.new($k, @b).raku, "$k\()") };

# Output. Every way to call say, put, note and print with a nested junction, in one program of its own.
my @ways = 'R (1|(2|3))', '(1|(2|3)).&R', '(1|(2|3)).R', 'R (1|(2|3)):';
my $printed = do { my @calls = (<say put note print> X @ways).map(-> ($r, $w) { my $c = $w.subst('R', $r, :g); "\$*OUT.print('<'); \$*ERR.print('<'); $c; \$*OUT.print('>'); \$*ERR.print('>')" }); my $p = run $*EXECUTABLE, '-e', @calls.join(";\n"), :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ($out.comb(/ '<' <( .*? )> '>' /).List, $err.comb(/ '<' <( .*? )> '>' /).List) };
my %print-want = say => ("any(1, any(2, 3))\n", ''), put => ("1\n2\n3\n", ''), note => ('', "any(1, any(2, 3))\n"), print => ('123', '');
law 'say and note write the gist of a junction, put and print every value', (<say put note print> X ^4).map({ .List.item }).List, -> ($r, $w) { my $i = <say put note print>.first($r, :k) * 4 + $w; ('out' => same-str($printed[0][$i] // 'nothing', %print-want{$r}[0]), 'err' => same-str($printed[1][$i] // 'nothing', %print-want{$r}[1])) };

done-laws;
