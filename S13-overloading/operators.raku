# Laws behind roast/S13-overloading/operators.t, metaoperators.t, multiple-signatures.t and fallbacks-deep.t (operators.rakudo.moar is a fudged copy)
# Not covered: a Callable object bound to &prefix:<...> (skipped for Rakudo); the is_run check about interpolation of a new operator. S03-operators/custom.raku has the laws about precedence
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# A class with named methods, and the built-in operators overloaded to call them.
class V { has Int $.x; has Int $.y;
    method of(Int $x, Int $y) { V.new(:$x, :$y) }
    method plus(V $o) { V.of($!x + $o.x, $!y + $o.y) }
    method times(Int $k) { V.of($!x * $k, $!y * $k) }
    method dot(V $o) { $!x * $o.x + $!y * $o.y }
    method key() { "$!x,$!y" } }
multi sub infix:<+>(V $a, V $b) { $a.plus($b) }
multi sub infix:<->(V $a, V $b) { $a.plus($b.times(-1)) }
multi sub infix:<*>(V $a, Int $k) { $a.times($k) }
multi sub infix:<*>(Int $k, V $a) { $a.times($k) }
multi sub infix:<*>(V $a, V $b) { $a.dot($b) }
multi sub prefix:<->(V $a) { $a.times(-1) }
multi sub infix:<==>(V $a, V $b) { $a.key eq $b.key }
sub postfix:<§>($v) { $v ~~ V ?? $v.times(2) !! $v * 2 }
sub infix:<wtf>($a, $b) { $a ~ 'WTF' ~ $b }

my @vs    = (^60).map({ V.of(rnd(21) - 10, rnd(21) - 10) }).List;
my @three = triples-of(@vs, @vs, @vs, :n(120));
my @ints  = (-20 .. 20).list;
my @words = words-domain(:n(30));
my @w3    = triples-of(@words, @words, @words, :n(120));
sub keys-of(@l) { @l.map(*.key).List }

law 'an overloaded operator is the method it calls', @three, -> $a, $b, $c { my $k = $c.x;
    ('+' => same-str(($a + $b).key, $a.plus($b).key), '-' => same-str(($a - $b).key, $a.plus($b.times(-1)).key), '* Int' => same-str(($a * $k).key, $a.times($k).key), 'Int *' => same-str(($k * $a).key, $a.times($k).key),
     '* V' => equal($a * $b, $a.dot($b)), 'prefix -' => same-str((-$a).key, $a.times(-1).key), 'postfix' => same-str($a§.key, $a.times(2).key), '==' => ($a == $b) === ($a.key eq $b.key)) };
law 'the laws of its method become laws of the operator', @three, -> $a, $b, $c {
    ('commutes' => $a + $b == $b + $a, 'associates' => ($a + $b) + $c == $a + ($b + $c), 'distributes' => ($a + $b) * 3 == $a * 3 + $b * 3, 'negation' => $a - $b == $a + -$b, 'precedence' => $a + $b * 2 == $a + ($b * 2)) };
law 'the built-in meaning stays for other types', pairs-of(@ints, @ints), -> $a, $b { ('+' => same($a + $b, $b - -$a), '*' => same($a * 3, $a + $a + $a), '-' => same(-$a, 0 - $a), '==' => ($a == $b) === ($a === $b), 'postfix' => same($b§, $b + $b)) };
law 'op= is made from op', @three, -> $a, $b, $c { my $x = $a; $x += $b; $x -= $c; $x *= 2; my $w = 'OMG'; $w wtf= 'BBQ'; ('V' => same-str($x.key, (($a + $b - $c) * 2).key), 'Str' => same-str($w, 'OMGWTFBBQ')) };
law 'the reductions', @three, -> $a, $b, $c { ('[+]' => same-str(([+] $a, $b, $c).key, ($a + $b + $c).key), '[\+]' => alike(keys-of(([\+] $a, $b, $c)), keys-of(($a, $a + $b, $a + $b + $c))), 'reduce' => same-str(($a, $b, $c).reduce(&infix:<+>).key, ($a + $b + $c).key)) };
law 'R, Z, X and the hypers', @three, -> $a, $b, $c { my $k = $c.y;
    ('R' => same-str(($a R- $b).key, ($b - $a).key), 'Z' => alike(keys-of((($a, $b) Z+ ($b, $c))), keys-of(($a + $b, $b + $c))), 'X' => alike(keys-of((($a, $b) X+ ($b, $c))), keys-of(($a + $b, $a + $c, $b + $b, $b + $c))),
     '»+«' => alike(keys-of((($a, $b) »+« ($b, $c))), keys-of(($a + $b, $b + $c))), '»*»' => alike(keys-of((($a, $b) »*» $k)), keys-of(($a * $k, $b * $k))), 'prefix' => alike(keys-of((-« ($a, $b))), keys-of((-$a, -$b)))) };
law 'a new infix takes every metaoperator', @w3, -> $a, $b, $c { my &w = { $^x ~ 'WTF' ~ $^y };
    ('[ ]' => same-str(([wtf] $a, $b, $c), w(w($a, $b), $c)), 'R' => same-str($a Rwtf $b, w($b, $a)), 'X' => alike((($a, $b) Xwtf ($b, $c)).List, (w($a, $b), w($a, $c), w($b, $b), w($b, $c))), 'Z' => alike((($a, $b) Zwtf ($b, $c)).List, (w($a, $b), w($b, $c))),
     '>><<' => alike((($a, $b) >>wtf<< ($b, $c)).List, (w($a, $b), w($b, $c))), '<<>>' => alike((($a, $b) <<wtf>> $c).List, (w($a, $c), w($b, $c))), '>>>>' => alike((($a, $b) >>wtf>> $c).List, (w($a, $c), w($b, $c))), '<<<<' => alike(($a <<wtf<< ($b, $c)).List, (w($a, $b), w($a, $c)))) };
law 'any sub is an infix between [ ], and a reduction between [[ ]]', triples-of(@ints, @ints, @ints), -> $a, $b, $c { my sub f($x, $y) { $x * 2 - $y }; my sub cat { $^a ~ $^b };
    ('[&f]' => same($a [&f] $b, f($a, $b)), 'twice' => same($a [&f] $b [&f] $c, f(f($a, $b), $c)), '[[&f]]' => same-str(([[&cat]] $a, $b, $c), "$a$b$c")) };
law 'the comma reduced in steps gives the beginnings of the list', int-lists(:n(60)), -> $l { alike(([\,] $l.list).map(*.List).List, (1 .. $l.elems).map({ $l.head($_).List }).List) };
law 'reducing with a condition after it is a reduction of the result', int-lists(:n(60)), -> $l { my @l = $l.list; equal([+](@l.grep: * > 0), @l.grep(* > 0).sum) };
law 'a hyper assignment to a slice gives the value to each key', lists-of(@words, :n(60)), -> $l { my $a; my @k = $l.unique; $a{@k} »=» 42 if @k; !@k || equal($a.elems, @k.elems) && so($a.values.map(* == 42).all) };

# Candidates chosen by type, from either side.
class Base     { has $.value }
class Exponent { has $.value }
multi sub infix:<+>(Base $b, Exponent $e) { $b.value ** $e.value }
multi sub infix:<+>(Exponent $e, Base $b) { $b + $e }
law 'two signatures let the operands come in either order', (|((2, 5), (5, 2)), |pairs-of((-5 .. 5).list, (0 .. 9).list, :n(60))).List, -> $b, $e { my $x = Base.new(value => $b); my $y = Exponent.new(value => $e); my $z = $x; $z += $y;
    ('b + e' => same($x + $y, $b ** $e), 'e + b' => same($y + $x, $b ** $e), '+=' => same($z, $b ** $e)) };
sub postfix:<!>($n) { $n < 2 ?? 1 !! ($n - 1)! * $n }
law 'a postfix may use itself, and may follow a dot', (0 .. 25).list, -> $n { same($n!, [*] 1 .. $n) && same($n.!, $n!) };

# Subscripts.
law 'AT-KEY is called once for each key of a slice, in order', lists-of(@words, :n(60)), -> $l { my @seen; my class A does Associative { method AT-KEY($k) { @seen.push($k); $k.uc } }; my $r = A.new{$l.list}; my $one = A.new<foo>;
    ('keys' => alike(@seen.List, (|$l, 'foo')), 'values' => alike($r.List, $l.map(*.uc).List), 'one' => same-str($one, 'FOO'),
     'a multi with an invocant, and two words' => do { my @keys; my $i = 0; my class B does Associative { multi method AT-KEY(B:D: $key) { push @keys, $key; ++$i } }; alike(B.new<foo bar>.List, (1, 2)) && alike(@keys.List, <foo bar>) }) };
law 'AT-POS and elems give a class its [ ]', (1 .. 12).list, -> $n { my class Squares does Positional { has $.n; method AT-POS($i) { $i ** 2 }; method elems { $!n }; method EXISTS-POS($i) { 0 <= $i < $!n } }; my $s = Squares.new(:$n);
    ('[i]' => equal($s[$n - 1], ($n - 1) ** 2), 'from the end' => equal($s[*-1], ($n - 1) ** 2), 'slice' => alike($s[0, 1, 2].List, (0, 1, 4)), ':exists' => ($s[$n]:exists) === False && ($s[$n - 1]:exists) === True) };

# An object as the code of an operator.
class Signer does Callable { has Str $.mark; has $.calls is rw = 0; method CALL-ME($msg) { $!calls++; "$msg $!mark" } }
my constant &prefix:<signed> = Signer.new(mark => '-- me');
law 'a Callable object can be the code of an operator', @words, -> $w { my $was = &prefix:<signed>.calls; my $once = signed $w; same-str($once, "$w -- me") && same-str((signed (signed $w)), "$w -- me -- me") && &prefix:<signed>.calls == $was + 3 };

done-laws;
