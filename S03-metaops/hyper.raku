# Laws behind roast/S03-metaops/hyper.t and eager-hyper.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub fails($type, &code) { my $r = try code(); my $e = $!; $e = $r.exception if !$e && $r ~~ Failure; $r.defined; $e ~~ $type }
my @x  = flat ints(:n(50)), small-rats(:n(50));
my @l  = lists-of(@x, :n(100), :max(6));
my @ne = @l.grep(*.elems).list;
my @same-length = (^150).map({ my $n = rnd(6); ([(^$n).map({ one-of(@x) })], [(^$n).map({ one-of(@x) })]) }).List;   # two arrays of one length
my @ll = pairs-of(@ne, @ne);

law '»op« on lists of one length is the operator on each pair', @same-length, -> @p, @q {
    ('+' => alike(@p »+« @q, [(^@p).map({ @p[$_] + @q[$_] })]), '-' => alike(@p »-« @q, [(^@p).map({ @p[$_] - @q[$_] })]), '*' => alike(@p »*« @q, [(^@p).map({ @p[$_] * @q[$_] })]),
     '~' => alike(@p »~« @q, [(^@p).map({ @p[$_] ~ @q[$_] })]), '<=>' => alike(@p »<=>« @q, [(^@p).map({ @p[$_] <=> @q[$_] })]), 'max' => alike(@p »max« @q, [(^@p).map({ @p[$_] max @q[$_] })]),
     '==' => alike(@p »==« @q, [(^@p).map({ @p[$_] == @q[$_] })])) };
law 'on lists of one length the four forms agree', @same-length, -> @p, @q { my @r = @p »+« @q; alike(@p «+» @q, @r) && alike(@p »+» @q, @r) && alike(@p «+« @q, @r) };
law 'the ASCII forms are the Unicode ones',  @same-length, -> @p, @q { alike(@p >>+<< @q, @p »+« @q) && alike(@p <<+>> @q, @p «+» @q) && alike(@p >>+>> @q, @p »+» @q) && alike(@p <<+<< @q, @p «+« @q)
    && alike(@p >>*>> 2, @p »*» 2) && alike(-<< @p, -« @p) && alike(@p>>.abs, @p».abs) };
law '»op« on lists of different lengths fails', @ll.grep(-> ($p, $q) { +$p != +$q }).list, -> @p, @q { fails(X::HyperOp::NonDWIM, { @p »+« @q }) };
law 'the pointed side is repeated to fit the other', @ll, -> @p, @q {
    ('»+»' => alike(@p »+» @q, [(^@p).map({ @p[$_] + @q[$_ % @q] })]), '«+«' => alike(@p «+« @q, [(^@q).map({ @p[$_ % @p] + @q[$_] })]),
     '«+»' => alike(@p «+» @q, [(^max(+@p, +@q)).map({ @p[$_ % @p] + @q[$_ % @q] })]), 'lengths' => equal((@p »+» @q).elems, +@p) && equal((@p «+« @q).elems, +@q) && equal((@p «+» @q).elems, max(+@p, +@q))) };
law 'a list op a single value is map',       pairs-of(@l, @x), -> @p, $v {
    alike(@p »+» $v, [@p.map(* + $v)]) && alike($v «+« @p, [@p.map($v + *)]) && alike(@p »*» $v, [@p.map(* * $v)]) && alike(@p »-» $v, [@p.map(* - $v)]) && alike($v «-« @p, [@p.map($v - *)])
    && alike(@p «+» $v, [@p.map(* + $v)]) && alike(@p »~» 'x', [@p.map(* ~ 'x')]) && alike(@p »=>» $v, [@p.map(* => $v)]) };
law 'a single value on the blunt side fails', pairs-of(@ne.grep(*.elems > 1), @x), -> @p, $v { fails(X::HyperOp::NonDWIM, { @p »+« $v }) && fails(X::HyperOp::NonDWIM, { @p «+« $v }) };
law 'two single values give the plain result', pairs-of(@x, @x), -> $a, $b { same($a »+« $b, $a + $b) && same($a «-» $b, $a - $b) && same($a »*» $b, $a * $b) };
law 'hyper prefix, postfix and method are map', @l, -> @p { my @inc = @p.list; @inc»++; my @dec = @p.list; @dec»--;
    ('-«' => alike(-« @p, [@p.map(-*)]), '+^«' => alike(?« @p, [@p.map(?*)]), '».abs' => alike(@p».abs, [@p.map(*.abs)]), '».Str' => alike(@p».Str, [@p.map(*.Str)]),
     '»++' => alike(@inc, [@p.map(* + 1)]), '»--' => alike(@dec, [@p.map(* - 1)]), '».&f' => alike(@p».&{ $_ * 2 }, [@p.map(* * 2)]), '».method with arguments' => alike(@p».round(1), [@p.map(*.round(1))])) };
law 'the result is as long as the list, and of its kind', @l, -> @p { (@p »+» 1) ~~ Array && (@p.List »+» 1) ~~ List && !((@p.List »+» 1) ~~ Array) && equal((@p »+» 1).elems, +@p) && (@p.List».abs) ~~ List };
law 'hyper keeps the shape of nested lists', pairs-of(@ne, @ne), -> @p, @q { my @n = [@p.list], [[@q.list], @p[0]];
    alike(@n »+» 1, [[@p.map(* + 1)], [[@q.map(* + 1)], @p[0] + 1]]) && alike(-« @n, [[@p.map(-*)], [[@q.map(-*)], -@p[0]]]) && alike(@n »+« @n, @n »*» 2) && alike(@n».abs.map(*.elems).List, (+@p, 2)) };
law 'hyper assignment changes the list in place', @same-length, -> @p, @q { my @a = @p.list; @a »+=« @q; my @b = @p.list; @b »*=» 3; my @c = @p.list; @c »-=» @q[0] // 0; my @d = @p.list; @d »~=» 'z';
    alike(@a, @p »+« @q) && alike(@b, @p »*» 3) && alike(@c, @p »-» (@q[0] // 0)) && alike(@d, @p »~» 'z') };
law 'hyper is eager: the work is done even when the result is not used', (0 .. 9).list, -> $n { my @p = ^$n; my $k = 0; @p».&{ $k++ }; my @seen; @p».&{ @seen.push($_) }; @p»++;
    equal($k, $n) && alike(@p, [1 .. $n]) && alike(@seen.sort.List, (^$n).List) };
law 'hyper on ranges and Seqs works on their elements', pairs-of((0 .. 8).list, (1 .. 5).list), -> $n, $k { alike((1 .. $n) »+» $k, (1 .. $n).map(* + $k).List) && alike((1 .. $n).map(* * 2) »-» $k, (1 .. $n).map(* * 2 - $k).List)
    && alike((1 .. $n) »*« (1 .. $n), (1 .. $n).map(* ** 2).List) };

# Hashes: the operator works on the values, key by key.
my @keys = <a b c d e>;
my @hh = (^150).map({ my %p = (^rnd(5)).map(-> $ { one-of(@keys) => rnd(20) }); my %q = (^rnd(5)).map(-> $ { one-of(@keys) => rnd(20) }); (%p, %q) }).List;
law 'a hash op a single value maps the values', @hh, -> %p, %q { alike(%p »+» 1, %p.map({ .key => .value + 1 }).Hash) && alike(-« %p, %p.map({ .key => -.value }).Hash) && alike(%p».succ, %p.map({ .key => .value + 1 }).Hash)
    && alike(%p »*» 2, %p »+« %p) };
law 'two hashes: »« takes every key, «» the common ones, »» the left ones, «« the right ones', @hh, -> %p, %q {
    ('»+«' => alike((%p »+« %q).keys.sort.List, (flat %p.keys, %q.keys).unique.sort.List), '«+»' => alike((%p «+» %q).keys.sort.List, %p.keys.grep({ %q{$_}:exists }).sort.List),
     '»+»' => alike((%p »+» %q).keys.sort.List, %p.keys.sort.List), '«+«' => alike((%p «+« %q).keys.sort.List, %q.keys.sort.List)) };
law 'where both hashes have a key the values are combined, else the value is kept', @hh, -> %p, %q { my %r = %p »+« %q;
    so all(%r.keys.map({ %r{$_} == ((%p{$_}:exists) && (%q{$_}:exists) ?? %p{$_} + %q{$_} !! %p{$_} // %q{$_}) })) && so all((%p «+» %q).map({ .value == %p{.key} + %q{.key} })) };
law 'hyper assignment on a hash',            @hh, -> %p, %q { my %a = %p; %a »+=» 5; my %b = %p; %b»++; alike(%a, %p »+» 5) && alike(%b, %p »+» 1) };

# The operator may be a function or an assignment form of one.
law 'hyper takes a function as its operator', @same-length, -> @p, @q { my &f = -> $a, $b { $a * 2 - $b }; alike(@p »[&f]« @q, [(^@p).map({ f(@p[$_], @q[$_]) })]) && alike(@p »[&f]» 1, [@p.map({ f($_, 1) })])
    && alike(@p «[&infix:<->]» @q, @p «-» @q) };
law 'hyper with the sub of an assignment operator assigns', @same-length, -> @p, @q { my &add = &[+=]; my &mul = &[*=]; my &minus = &[-=];
    my @a = @p.list; my @r = @a »[&add]« @q; my @b = @p.list; my @r2 = @b »[&mul]» 2; my $s = 5; my $t = $s »[&minus]« 2;
    alike(@a, @p »+« @q) && alike(@r, @p »+« @q) && alike(@b, @p »*» 2) && same($s, 3) && same($t, 3) };

done-laws;
