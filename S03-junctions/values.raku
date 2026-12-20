# Laws behind roast/S03-junctions/autothreading.t, misc.t and associative.t:
# junctions on the left of ~~, what their values are when lists, junctions and undefined values are among them, and junctions as values themselves.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @x = (-3 .. 6).list;
my @kind = <any all one none>;
my @l = lists-of(@x, :n(120), :max(5));
my @ne = @l.grep(*.elems).List;
sub junction($kind, @v) { $kind eq 'any' ?? any(@v) !! $kind eq 'all' ?? all(@v) !! $kind eq 'one' ?? one(@v) !! none(@v) }
sub holds($kind, $hits, $n) { $kind eq 'any' ?? $hits > 0 !! $kind eq 'all' ?? $hits == $n !! $kind eq 'one' ?? $hits == 1 !! $hits == 0 }
sub values-of(Mu $j) { my @v; (-> Any $v { @v.push: $v })($j); @v }
sub shown($kind, @parts) { "$kind\(@parts.join(', ')\)" }

# On the left of ~~.
my %is-a = 'Int' => <Int Cool Real Numeric Any Mu>, 'Rat' => <Rat Cool Real Numeric Any Mu>, 'Num' => <Num Cool Real Numeric Any Mu>, 'Str' => <Str Cool Stringy Any Mu>, 'Bool' => <Bool Int Cool Real Numeric Any Mu>, 'Pair' => <Pair Any Mu>;      # what each kind of value is
my %types = :Int(Int), :Rat(Rat), :Num(Num), :Str(Str), :Bool(Bool), :Cool(Cool), :Real(Real), :Numeric(Numeric), :Any(Any);
my @values = 42, 1, 2.5, 1.0, 1e0, '3', 'foo', True, False, (a => 1);
law 'a junction ~~ a type asks every value, but ~~ Junction and ~~ Mu ask the junction', triples-of(@kind, lists-of(@values, :n(120), :max(4)), %types.keys.sort.List), -> $k, $l, $name { my $hits = +$l.grep({ $name eq any(%is-a{.^name}) }); my Mu $j = junction($k, $l.list); my $T = %types{$name};
    ('~~' => same(?($j ~~ $T), holds($k, $hits, +$l)), '!~~' => same(?($j !~~ $T), !holds($k, $hits, +$l)), 'Junction' => same($j ~~ Junction, True) && same($j ~~ Mu, True)) };
law 'a junction ~~ Bool: the values are asked for their type, not their truth', triples-of(@kind, lists-of((42, 'foo', True, False), :n(80), :max(3)), [1]), -> $k, $l, $ { same(?(junction($k, $l.list) ~~ Bool), holds($k, +$l.grep({ .^name eq 'Bool' }), +$l)) };
law 'a junction ~~ a Range asks every value', triples-of(@kind, lists-of((0, 1, 3, 4, 7, 8, 10, 13), :n(120), :max(4)), (1 .. 7, 0 ..^ 10, 4 .. 4)), -> $k, $l, $r { same(?(junction($k, $l.list) ~~ $r), holds($k, +$l.grep({ $r.min <= $_ && ($r.excludes-max ?? $_ < $r.max !! $_ <= $r.max) }), +$l)) };
law 'Junction is a Mu and no Any; Mu is no Junction', [1], -> $ { same(Mu ~~ Junction, False) && same(Junction ~~ Junction, True) && same(Junction ~~ Mu, True) && same(Any ~~ Junction, False) && same(Junction.^isa(Any).so, False) };
law 'a junction ~~ a regex is the junction of the matches', pairs-of(@kind, lists-of(<foo bar boo a b 4 45 5>, :n(120), :max(4))), -> $k, $l { my Mu $o = junction($k, $l.list) ~~ /o+/; my Mu $d = junction($k, $l.list) ~~ /^ \d+ $/;
    same-str($o.gist, shown($k, $l.map({ my $n = .comb.grep('o').elems; $n ?? '｢' ~ 'o' x $n ~ '｣' !! 'Nil' }))) && same-str($d.gist, shown($k, $l.map({ $_ eq '4' | '45' | '5' ?? "｢$_｣" !! 'Nil' }))) };
law 'a hash subscripted by a junction, matched by a regex', [1], -> $ { my %h = 0 => 'foo', 1 => 'foot', 2 => 'bar'; same(?(%h{all(0, 1)} ~~ /^foo/), True) && same(?(%h{all(0, 1, 2)} ~~ /^foo/), False) && same(?(%h{one(0, 2)} ~~ /^foo/), True) };

# Lists among the values.
my %forms = 'any' => (-> |c { any(|c) }, *.any), 'all' => (-> |c { all(|c) }, *.all), 'one' => (-> |c { one(|c) }, *.one), 'none' => (-> |c { none(|c) }, *.none);
law 'two lists given to any, all, one or none are two values; a list alone gives its elements', (|(|@kind.map(-> $k { |(((1, 2, 3), (4, 5, 6)), ((1, 2, 4), (4, 5, 6)), ((4, 5, 6), (4, 5, 6)), ((4, 5, 6), (4, 5, 6, 7)), ((1, 2, 3, 4), (4, 5, 6, 7))).map(-> ($p, $q) { ($k, $p, $q) }) })), |triples-of(@kind, @ne, @ne)).List, -> $k, $p, $q { my ($make, $method) = %forms{$k}.list; my \a = $p.List; my \b = $q.List; my $same = $p.join(' ') eq $q.join(' ');
    ('function' => same-str(($make(a, b) eqv a).gist, shown($k, (True, $same))) && same-str(($make(a, b) == 2).gist, shown($k, (a.elems == 2, b.elems == 2))) && same(?($make(a, b) eqv b), holds($k, 1 + $same, 2)), 'method' => same-str(((a, b).$method == 3).gist, shown($k, (a.elems == 3, b.elems == 3))) && same-str(((a, b).$method eq a.join(' ')).gist, shown($k, (True, $same))),
     'one list' => same-str(($make(a) == 2).gist, shown($k, a.map(* == 2))) && same(?($make(a) == 2), holds($k, +$p.grep(2), +$p)) && same-str((a.$method == 2).gist, shown($k, a.map(* == 2))), 'values and a list' => same-str(($make(1, 2, 3, b) == 3).gist, shown($k, (False, False, True, b.elems == 3)))) };
law 'a Range beside another value stays one value', pairs-of((1 .. 9).list, (1 .. 9).list), -> $a, $b { my Mu $j = (1 .. $a) | ($b .. $b + 5); same-str($j.max.gist, "any($a, {$b + 5})") && ?($j.max == $a) && same-str(any(1 .. $a, 7).elems.gist, "any($a, 1)") };

# Nested junctions.
law 'operators make the junctions that the functions make, nested as written', triples-of(@x, @x, @x), -> $a, $b, $c { my ($p, $q) = "$a, $b", "$c, 9";
    ('^' => same-str((($a | $b) ^ ($c & 9)).raku, "one(any($p), all($q))") && same-str(one(any($a, $b), all($c, 9)).raku, "one(any($p), all($q))"), '&' => same-str((($a | $b) & ($c & 9)).raku, "all(any($p), all($q))") && same-str(all(any($a, $b), all($c, 9)).raku, "all(any($p), all($q))"), '|' => same-str((($a | $b) | ($c & 9)).raku, "any(any($p), all($q))") && same-str(any(any($a, $b), all($c, 9)).raku, "any(any($p), all($q))")) };
law 'whichever way they are nested, junctions of one kind hold all the values', (|(|@kind.map({ |(($_, (1, 2), (3,)), ($_, (1,), (2, 3))) })), |triples-of(@kind, @ne, @ne)).List, -> $k, $p, $q { my Mu $left = junction($k, (junction($k, $p.list), $q.tail)); my Mu $right = junction($k, ($p[0], junction($k, $q.list))); alike(values-of($left).sort.List, (|$p, $q.tail).sort.List) && alike(values-of($right).sort.List, ($p[0], |$q).sort.List) };

# Defined or not.
law '.defined asks every value', pairs-of(@kind, lists-of((42, 666, 'x', Str, Int, Failure.new), :n(200), :max(4))), -> $k, $l { my $n = +$l.grep({ $_ ~~ Failure ?? False !! .raku ne 'Str' | 'Int' }); my @v := $l.List; same(junction($k, @v).defined, holds($k, $n, +$l)) && same(defined(junction($k, @v)), holds($k, $n, +$l)) };

# Junctions as values.
law 'Junction.new with a type is the function of that name', pairs-of(@kind, @l), -> $k, $l { my Mu $j = Junction.new([$l.list], type => $k); my Mu $f = junction($k, $l.list); same-str($j.raku, shown($k, $l.list)) && same-str($f.raku, shown($k, $l.list)) && same-str(Junction.new($k, $l.list).raku, shown($k, $l.list)) };
law '.Str gives a junction, .gist and .raku a string; EVAL of .raku gives the junction back', pairs-of(@kind, lists-of(<foo bar ber a 1>, :n(8), :max(3))), -> $k, $l { my Mu $j = junction($k, $l.map(*.Str).List); my Mu $s = $j.Str; my Mu $back = EVAL $j.raku; $s ~~ Junction && same($j.gist.WHAT.raku, 'Str') && same($j.raku.WHAT.raku, 'Str') && same-str($j.gist, shown($k, $l.list)) && same-str($j.raku, shown($k, $l.map('"' ~ * ~ '"'))) && same-str($back.raku, $j.raku) && $back ~~ Junction };
law 'gist and raku of a junction ask its values for theirs', pairs-of(@kind, @ne), -> $k, $l { my class Own { has $.v; multi method gist(Own:D:) { "gist$!v" }; multi method raku(Own:D:) { "raku$!v" }; multi method Str(Own:D:) { "Str$!v" } }; my Mu $j = junction($k, $l.map({ Own.new(v => $_) }).List); same-str($j.gist, shown($k, $l.map('gist' ~ *))) && same-str($j.raku, shown($k, $l.map('raku' ~ *))) };
law 'junctions of the same values are the same value in two containers', (|(((1, 2, 3), (1, 2, 3)), ((1, 2, 3), (2, 3, 1))), |pairs-of(@ne, @ne)).List, -> $p, $q { my \a = any($p.list); my \b = any($p.list); my \c = any($q.list); same(a.WHICH === b.WHICH, True) && same(a.WHICH === c.WHICH, $p.join(" ") eq $q.join(" ")) && !(a =:= b) && same(a.WHICH === all($p.list).WHICH, False) };
law 'a variable takes a junction, gives it to another, and lets it go', pairs-of(@ne, @x), -> $l, $x { my Mu $j = any($l.list); my Mu $k; $k = $j; my $first = same-str(WHAT($k).gist, '(Junction)') && same-str($k.raku, shown('any', $l.list)); $j = $x; $first && same($j, $x) && $j !~~ Junction && $k ~~ Junction };
law 'for takes a junction as one item',      @l, -> $l { my @seen; @seen.push(.^name) for any($l.list); alike(@seen, ['Junction']) };
law 'a junction as subscript makes every key', lists-of(<a b c 0 1>, :n(60), :max(4)).map({ .unique.List }).List, -> $k { my %h; %h{any($k.list)}.push: 42; my %g; %g{all($k.list)}.push: 1, 2; alike(%h, %($k.map({ $_ => [42] }))) && alike(%g, %($k.map({ $_ => [1, 2] }))) };
law '|=, &= and ^= make the junction of old and new', pairs-of(@x, @x), -> $a, $b { my Mu $j = $a; $j |= $b; my Mu $k = $a; $k &= $b; my Mu $l = $a; $l ^= $b; same-str($j.raku, "any($a, $b)") && same-str($k.raku, "all($a, $b)") && same-str($l.raku, "one($a, $b)") };

done-laws;
