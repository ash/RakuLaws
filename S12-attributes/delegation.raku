# Laws behind roast/S12-attributes/delegation.t and roast/S12-methods/delegation.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @values = flat ints(:n(50)), strings(:n(50)), small-rats(:n(20));

role Speaks { method hi { 'role hi' }; method awesome { 'yeah' } }
class Engine { has $.v is rw; has $.fixed; method hi { "hi $!v" }; method cool { "cool $!v" }; method twice($x, :$suffix = '') { "$x$x$suffix" }; method all(*@a, *%h) { (@a.List, %h.Map) } }
class Other { method hi { 'other hi' }; method cool { 'other cool' }; method only-other { 'only other' } }

law 'handles passes the call and its arguments to the attribute', pairs-of(@values, @values), -> $x, $y { my class F { has $.e handles <hi cool twice all> }; my $e = Engine.new(v => $x); my $f = F.new(:$e);
    ('hi' => same-str($f.hi, $e.hi), 'cool' => same-str($f.cool, $e.cool), 'arguments' => same-str($f.twice($y, suffix => '!'), "$y$y!"), 'slurpy' => alike($f.all($x, $y, k => $x), $e.all($x, $y, k => $x)), 'not the type' => $f !~~ Engine) };
law 'only the names listed are delegated',         @values, -> $x { my class F { has $.e handles 'hi' }; my $f = F.new(e => Engine.new(v => $x)); same-str($f.hi, "hi $x") && throws-a({ $f.cool }, X::Method::NotFound) };
law 'a delegated call with no object to go to throws', <hi cool>, -> $name { my class F { has $.e handles <hi cool> }; throws-a({ F.new."$name"() }) };
law 'a pair renames: the new name works, the old does not', @values, -> $x { my class F { has $.e handles (:hello<hi>, chill => 'cool', 'twice') }; my $f = F.new(e => Engine.new(v => $x));
    ('hello' => same-str($f.hello, "hi $x"), 'chill' => same-str($f.chill, "cool $x"), 'plain' => same-str($f.twice($x), "$x$x"), 'old name' => throws-a({ $f.hi }, X::Method::NotFound)) };
law 'handles with a role or a class delegates the methods of that type', @values, -> $x { my class F { has $.e handles Speaks }; my class G { has $.e handles Other }; my class Talker does Speaks { method sucks { 'boo' } }; my $f = F.new(e => Talker.new); my $g = G.new(e => Engine.new(v => $x));
    ('role' => $f.hi eq 'role hi' && $f.awesome eq 'yeah', 'not others' => throws-a({ $f.sucks }, X::Method::NotFound), 'not the role' => $f !~~ Speaks, 'class' => same-str($g.hi, "hi $x"), 'class cool' => same-str($g.cool, "cool $x")) };
law 'handles with a regex delegates the names it matches', @values, -> $x { my class F { has $.e handles /^ [hi|co]/ }; my $f = F.new(e => Engine.new(v => $x)); same-str($f.hi, "hi $x") && same-str($f.cool, "cool $x") && throws-a({ $f.twice(1) }, X::Method::NotFound) };
law 'handles * is tried after the methods of the class, the first * first', @values, -> $x { my class F { has $.one handles *; has $.two handles *; method hi { 'own' } }; my class Child is F { } 
    my &check = -> \t { my $f = t.new(one => Engine.new(v => $x), two => Other.new); ($f.hi, $f.cool, $f.twice($x)) };
    alike(check(F), ('own', "cool $x", "$x$x")) && alike(check(Child), ('own', "cool $x", "$x$x")) };
law 'delegation to an rw accessor can be assigned, to a ro one not', pairs-of(@values, @values), -> $x, $y { my class F { has Engine $.e handles <v fixed> }; my $f = F.new(e => Engine.new(v => $x, fixed => $x)); my $was = $f.v; $f.v = $y;
    ('read' => same($was, $x), 'written' => same($f.v, $y), 'through' => same($f.e.v, $y), 'ro' => throws-a({ $f.fixed = $y }), 'kept' => same($f.fixed, $x)) };
law 'changing the object behind changes the answers', pairs-of(@values, @values), -> $x, $y { my class F { has $.e is rw handles 'hi' }; my $f = F.new(e => Engine.new(v => $x)); my $one = $f.hi; $f.e = Engine.new(v => $y); my $two = $f.hi; $f.e = Other.new;
    same-str($one, "hi $x") && same-str($two, "hi $y") && same-str($f.hi, 'other hi') };
law 'a role with a delegating attribute gives the delegation to the class', @values, -> $x { my role R { has $.e handles <hi> }; my role W { has $.e handles * }; my class C does R { }; my class D does W { }
    same-str(C.new(e => Engine.new(v => $x)).hi, "hi $x") && throws-a({ C.new(e => Engine.new(v => $x)).cool }, X::Method::NotFound) && same-str(D.new(e => Engine.new(v => $x)).cool, "cool $x") };

# An object that delegates to its array or hash behaves as the array or hash: the same random steps on both.
my @ops  = <push pop shift unshift append splice reverse-in-place>;
my @runs = (^120).map({ (^(1 + rnd(12))).map({ (one-of(@ops[^4]), rnd(50)) }).eager.List }).List;
class Pseudo { has @!data handles <Str push pop elems shift unshift join AT-POS head tail List> }
law 'push, pop, shift and unshift through handles are those of an Array', @runs, -> $steps { my $p = Pseudo.new; my @a; my $agree = True;
    for $steps.list -> ($op, $v) { given $op { when 'push' { $p.push($v); @a.push($v) }; when 'unshift' { $p.unshift($v); @a.unshift($v) }; when 'pop' { if @a { $agree &&= $p.pop == @a.pop } }; when 'shift' { if @a { $agree &&= $p.shift == @a.shift } } } }
    ('results' => $agree, 'elems' => equal($p.elems, @a.elems), 'Str' => same-str(~$p, ~@a), 'join' => same-str($p.join('|'), @a.join('|')), 'List' => alike($p.List, @a.List), '[0]' => !@a || $p[0] == @a[0]) };
class PseudoHash { has %!data handles <AT-KEY EXISTS-KEY DELETE-KEY ASSIGN-KEY elems keys push Str> }
law 'the subscripts of a hash through handles',    @runs, -> $steps { my $p = PseudoHash.new; my %h;
    for $steps.list -> ($op, $v) { my $k = 'k' ~ $v % 7; if $op eq 'push' | 'unshift' { $p{$k} = $v; %h{$k} = $v } elsif $op eq 'pop' { $p{$k}:delete; %h{$k}:delete } }
    ('elems' => equal($p.elems, %h.elems), 'keys' => alike($p.keys.sort.List, %h.keys.sort.List), 'values' => alike((^7).map({ $p{"k$_"} }).List, (^7).map({ %h{"k$_"} }).List), 'exists' => alike((^7).map({ $p{"k$_"}:exists }).List, (^7).map({ %h{"k$_"}:exists }).List)) };

# handles on a method delegates to what the method returns.
law 'handles on a method delegates to its result', (0 .. 60).list, -> $n { my class A { has $.n; method Str handles <uc chars flip> { "ab$!n" }; method Int() handles <base is-prime> { $!n }; method half handles (:root<sqrt>) { $!n / 2 } }; my $a = A.new(:$n);
    ('uc' => same-str($a.uc, "AB$n"), 'chars' => equal($a.chars, "ab$n".chars), 'flip' => same-str($a.flip, "ab$n".flip), 'base' => same-str($a.base(16), $n.base(16)), 'is-prime' => $a.is-prime === $n.is-prime, 'renamed' => near($a.root, ($n / 2).sqrt)) };
law 'handles on a method of a role',               words-domain(:n(40)), -> $w { my role R { method foo handles <uc lc> { $w } }; my class C does R { }; same-str(R.new.uc, $w.uc) && same-str(C.new.lc, $w.lc) };

done-laws;
