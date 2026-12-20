# Laws behind roast/S13-overloading/typecasting-long.t and the CALL-ME part of operators.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @args = lists-of((1, 'a', 2.5, -3).list, :n(60), :max(4));

class Echo { method CALL-ME(|c) { c } }
law 'CALL-ME gets the arguments of the call', @args, -> $l { my $e = Echo.new; my $c = \(|$l); my %n = k => 1;
    ('x()' => alike($e(|$l), $c), 'x.()' => alike($e.(|$l), $c), 'method' => alike($e.CALL-ME(|$l), $c), 'named' => alike($e(|$l, |%n), \(|$l, :k(1))), 'type object' => alike(Echo.(|$l), $c)) };
class ByArity { multi method CALL-ME() { 'none' }; multi method CALL-ME($a) { "one $a" }; multi method CALL-ME($a, $b) { "two $a $b" } }
law 'a multi CALL-ME is chosen by the arguments', @args, -> $l { my $o = ByArity.new; my $want = ('none', "one {$l[0] // ''}", "two {$l[0] // ''} {$l[1] // ''}")[$l.elems];
    $l.elems < 3 ?? same-str($o(|$l), $want) && same-str($o.(|$l), $want) !! throws-a({ $o(|$l) }, X::Multi::NoMatch) };
law 'a call with the wrong number of arguments throws', (0 .. 4).list, -> $n { my class One { method CALL-ME($a) { $a } }; my $o = One.new; my @a = ^$n; $n == 1 ?? equal($o(|@a), 0) !! throws-a({ $o(|@a) }) };
law 'an object that is called may use its own state', (|(('', 2, 1), ('abcdef', 2, 1)), |triples-of(words-domain(:n(20)), (0 .. 5).list, (0 .. 5).list, :n(60))).List, -> $w, $i, $n { my class Part { has $.str; method CALL-ME($i, $k) { $!str.substr($i, $k) } }; my $p = Part.new(str => $w ~ 'abcdef'); same-str($p($i, $n), ($w ~ 'abcdef').comb.skip($i).head($n).join) };
law 'a list of subs called as one', int-lists(:n(40)), -> $l { my @got; my class All { has @.a; method add(&c) { @!a.push(&c); self }; method CALL-ME(|c) { @!a.map({ $_(|c) }).List } }; my $all = All.new; $all.add(* + 1); $all.add(* * 2);
    so($l.map({ $all($_) eqv ($_ + 1, $_ * 2) }).all) };
law 'a CALL-ME for the type object makes T(x) and T.(x) calls', @args.grep(*.elems == 1).List, -> $l { my class U { method CALL-ME(U:U: $x) { "called with $x" } }; my class N { method CALL-ME(N:U:) { 3 } }; my $v = $l[0];
    ('T(x)' => same-str(U($v), "called with $v"), 'T.(x)' => same-str(U.($v), "called with $v"), 'T.()' => equal(N.(), 3)) };
law 'a role with CALL-ME can be called as well', @args.grep(*.elems == 1).List, -> $l { my role R { multi method CALL-ME(::?ROLE:U: \v) { v.raku } }; my role S does R { }; my $v = $l[0]; same-str(R($v), $v.raku) && same-str(S.($v), $v.raku) };
law 'without CALL-ME, T(x) is a coercion: COERCE makes the object, or it is impossible', words-domain(:n(20)), -> $w { my role C { has $.val; method COERCE($val) { self.new(:$val) } }; my role D { }; my $c = C($w); ('COERCE' => $c ~~ C && same-str($c.val, $w), 'none' => throws-a({ D($w) }, X::Coerce::Impossible)) };
law 'T() and T(Any) are coercion types', ((Int(), Int(Any), 'Int(Any)'), (Str(), Str(Any), 'Str(Any)'), (Rat(), Rat(Any), 'Rat(Any)'), (Echo(), Echo(Any), 'Echo(Any)')), -> $t { $t[0].HOW ~~ Metamodel::CoercionHOW && $t[1].HOW ~~ Metamodel::CoercionHOW && same-str($t[0].^name, $t[2]) && same-str($t[1].^name, $t[2]) };

law 'a CALL-ME that is no multi, with no, one and two parameters, is called with ( ) and with .( )', (|((42, 43), (42, 42)), |pairs-of((1, 'a', 2.5, -3, 42, 43).list, (1, 'a', 2.5, -3, 42, 43).list)).List, -> $a, $b {
    my class None { method CALL-ME () { return 'none' } }; my class One { method CALL-ME ($a) { return "one $a" } }; my class Two { method CALL-ME ($a, $b) { return "two $a $b" } };
    my $none = None.new; my $one = One.new; my $two = Two.new;
    ('none' => $none() eq 'none' && $none.() eq 'none', 'one' => same-str($one($a), "one $a") && same-str($one.($a), "one $a"), 'two' => same-str($two($a, $b), "two $a $b") && same-str($two.($a, $b), "two $a $b")) };

done-laws;
