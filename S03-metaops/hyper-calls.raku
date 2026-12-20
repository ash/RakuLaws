# Laws behind roast/S03-metaops/hyper.t: what » calls on each element: methods, subscripts, callables and postfix operators,
# and which of them go down into the elements that are lists themselves.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Lists of 1 to 4 lists, each of 2 to 5 numbers, some of which are pairs of numbers in an array.
sub a-number { rnd(10) }
my @nested = (|([[2, 3], [4, [5, 6]]], [[1, 1],], [[7, 7, 2], [0, 1], [9, 8]]).map(*.item), |(^40).map({ [(^(1 + rnd(4))).map({ [(^(2 + rnd(4))).map({ rnd(4) ?? a-number() !! [a-number(), a-number()] })] })].item })).List;
my @flat-ones = @nested.map(-> $n { $n.map({ [.flat(:hammer)] }).Array.item }).List;     # with numbers only
# One text for values of any kind, hash order apart.
sub text(Mu \v) { v ~~ Junction ?? v.gist !! v ~~ QuantHash ?? v.^name ~ v.pairs.map(*.raku).sort.join(',') !! v ~~ Associative && v !~~ Pair ?? v.^name ~ v.pairs.map({ .key.raku ~ text(.value) }).sort.join(',') !! v.raku }
sub texts($l) { $l.map(-> Mu \v { text(v<>) }).join(' | ') }

# These take a list as one thing, so » gives them each element whole.
my @nodal = <all antipairs any Array Bag BagHash categorize(*.[0]) classify(*.[0]) combinations combinations(2) deepmap(*+1) duckmap(*+1) elems end first flat flatmap({$_}) grep(Int) hash Hash join(":") keys kv list List
    map(*.elems) max min minmax Mix MixHash nodemap(*.elems) none one pairs pairup permutations reduce(&[~]) produce(&[~]) repeated reverse rotate(1) rotor(2) rotor(1,:partial) Seq Set SetHash sort squish
    sum tree(*.reverse,*.reverse) unique unique(:with(&[eqv])) values [1] [0,1] [*-1] .[1] .[1;0] .[0;0]>;
my @even = <pairup hash Hash permutations combinations>;      # these want short lists, or an even number of elements
# Each call as source, under » and on one element. All are compiled at once, or each by itself where that fails.
my @sources = @nodal.map({ my $call = .starts-with('[' | '.') ?? $_ !! ".$_"; "(-> \\n \{ n»$call \}, -> \\x \{ x$call \})" });
my @compiled = (try EVAL '(' ~ @sources.join(', ') ~ ')') // @sources.map({ (try EVAL $_) // (-> \n { die 'does not compile' }, -> \x { }) });
my %compiled = @nodal Z=> @compiled;
law 'a method that is about the list is called on each element whole', pairs-of(@nodal, @nested, :n(500)).grep(-> ($m, $n) { !$m.starts-with(any(@even)) || $n.map(*.elems).all == 2 | 4 }).List, -> $m, $n { my ($hyper, $each) = %compiled{$m}.list;
    ('values' => same-str(texts($hyper($n)), texts((^$n).map(-> $i { $each($n[$i]).item }).List)), 'as many' => equal($hyper($n).elems, $n.elems)) };

law 'Slip, Supply, pick and roll are about the list too', @nested, -> $n {
    ('Slip' => alike($n».Slip.map(*.List).List, $n.map(*.List).List) && so($n».Slip.all ~~ Slip), 'Supply' => equal($n».Supply.elems, $n.elems) && so($n».Supply.all ~~ Supply) && alike($n».Supply.map(*.list.List).List, $n.map(*.List).List),
     'pick(*)' => alike($n».pick(*).map(*.map(*<>.raku).sort.List).List, $n.map(*.map(*<>.raku).sort.List).List), 'pick(2)' => so($n».pick(2).map(*.elems).all == 2),
     'roll(*)' => so((^$n).map(-> $i { ($n».roll(*)[$i].head(20)).map(*<>.raku).all eq $n[$i].map(*<>.raku).any }).all) && so($n».roll(*).map(*.is-lazy).all)) };
law 'a method that changes the list changes each element, and gives what it gives for one', @nested, -> $n {
    my @methods = (push => \((42, 43)), append => \(42, 43), unshift => \((42, 43)), prepend => \(42, 43), pop => \(), shift => \(), splice => \(0, 1));
    sub copy { $n.map({ .Array }).Array }
    @methods.map(-> $m { my ($a, $b) = copy(), copy(); my $c = $m.value;
        my $got = do given $m.key { when 'push' { $a».push(|$c) }; when 'append' { $a».append(|$c) }; when 'unshift' { $a».unshift(|$c) }; when 'prepend' { $a».prepend(|$c) }; when 'pop' { $a».pop }; when 'shift' { $a».shift }; default { $a».splice(|$c) } };
        $m.key => same-str(texts($got), texts($b.map({ ."{$m.key}"(|$c).item }).List)) && alike($a, $b) }).List };

# Other methods are for single values: those go down to the numbers, and the shape stays.
sub leaves($v, &f) { $v ~~ Positional ?? $v.map({ leaves($_, &f).item }).Array !! f($v) }
law 'a method about a single value goes down to the numbers, in the shape of the list', pairs-of(@nested, ('abs', 'succ', 'Str', 'sqrt', 'is-prime', 'eager', 'chars')), -> $n, $m {
    same-str(texts($n»."$m"()), texts(leaves($n, { $_."$m"() }))) };
law 'prefix and postfix operators go down to the numbers too', @nested, -> $n { my $up = leaves($n, *.self); my $down = leaves($n, *.self); my $pre = leaves($n, *.self); $up»++; $down»--; my $ = ++«$pre;
    ('-«' => alike(-«$n, leaves($n, -*)), '»++' => alike($up, leaves($n, * + 1)), '»--' => alike($down, leaves($n, * - 1)), '++«' => alike($pre, leaves($n, * + 1)), '»i' => alike($n»i, leaves($n, *i))) };

# The spellings of one call.
law 'the dotted, the ASCII and the quoted-name spellings are the same call', strings(:n(60)).rotor(3, :partial).map(*.List.item).List, -> $l { my $want = $l.map(*.chars).List;
    ('».' => alike($l».chars, $want), '.».' => alike($l.».chars, $want), '>>.' => alike($l>>.chars, $want), '.>>.' => alike($l.>>.chars, $want), '».""' => alike($l»."chars"(), $want), '>>.""' => alike($l>>."chars"(), $want)) };
law 'a postfix operator may have dots too', int-lists(:n(60)), -> $l { my $want = $l.map(* + 1).Array; my @a = $l.list; my @b = $l.list; my @c = $l.list; my @d = $l.list; my @e = $l.list; my @f = $l.list;
    @a»++; @b.»++; @c.».++; @d.>>.++; @e\  .»\  .++; (@f = $l.list)».++;
    ('»++' => alike(@a, $want), '.»++' => alike(@b, $want), '.».++' => alike(@c, $want), '.>>.++' => alike(@d, $want), 'unspace' => alike(@e, $want), '».++' => alike(@f, $want)) };
law '»i makes complex numbers',              lists-of(small-ints(:max(9)), :n(60)), -> $l { my $want = $l.list.map({ Complex.new(0, $_) }).List; my &post = &postfix:<»i>; alike($l.List»i, $want) && alike($l.List>>i, $want) && alike(post($l.List), $want) };

# The call variants. .? .+ and .* under » are the same call on each element, and the list methods keep their elements whole.
my $var = ().^lookup('elems');
law 'the variants of a call by name, as text, by a sub, by a method object and by a qualified name', @nested, -> $n { my $l = $n.map(*.List).List; my $sizes = $l.map(*.elems).List; my $ones = $sizes.map({ ($_,) }).List;
    my $all = $l.map({ (.elems xx .^can('elems').elems).List }).List;       # one for each class that has the method
    ('».' => alike($l».elems, $sizes) && alike($l»."elems"(), $sizes) && alike($l».&elems, $sizes) && alike($l».$var, $sizes) && alike($l».Any::elems, $sizes),
     '».?' => alike($l».?elems, $sizes) && alike($l».?"elems"(), $sizes) && alike($l».?&elems, $sizes) && alike($l».?$var, $sizes) && alike($l».?Any::elems, $sizes),
     '».+' => alike($l».+elems, $all) && alike($l».+"elems"(), $all) && alike($l».+&elems, $ones) && alike($l».+$var, $ones) && alike($l».+Any::elems, $ones),
     '».*' => alike($l».*elems, $all) && alike($l».*"elems"(), $all) && alike($l».*&elems, $ones) && alike($l».*$var, $ones) && alike($l».*Any::elems, $ones)) };
law 'a method name that is an expression is worked out once', @nested, -> $n { my $l = $n.map(*.List).List; my $sizes = $l.map(*.elems).List; my $all = $l.map({ (.elems xx .^can('elems').elems).List }).List; my $runs = 0;
    ('».' => alike($l»."{ $runs++; 'elems' }"(), $sizes) && equal($runs, 1), '».?' => alike($l».?"{ $runs++; 'elems' }"(), $sizes) && equal($runs, 2),
     '».+' => alike($l».+"{ $runs++; 'elems' }"(), $all) && equal($runs, 3), '».*' => alike($l».*"{ $runs++; 'elems' }"(), $all) && equal($runs, 4)) };
law 'a sub that is nodal takes each element whole, once; one that is not takes the numbers', @flat-ones, -> $n { my $l = $n.map(*.List).List; my $runs = 0; my $sizes = $l.map(*.elems).List; my $ones = $sizes.map({ ($_,) }).List;
    sub size($x) is nodal { $runs++; $x.elems }; sub twice($x) { $runs++; $x * 2 };
    ('».&' => alike($l».&size, $sizes) && equal($runs, +$l), '».?&' => alike($l».?&size, $sizes) && equal($runs, 2 * $l), '».+&' => alike($l».+&size, $ones) && equal($runs, 3 * $l), '».*&' => alike($l».*&size, $ones) && equal($runs, 4 * $l),
     'not nodal' => alike($l».&twice, $l.map(*.map(* * 2).List).List) && equal($runs, 4 * $l + $l.map(*.elems).sum)) };

# Elements that are code, hashes or objects.
law '».() calls each callable, with the arguments given', lists-of(small-ints(:max(9)), :n(60)), -> $l { my $code = $l.list.map(-> $v { -> $x = 0 { $v + $x } }).List; my $want = $l.List;
    ('».()' => alike($code».(), $want), '>>.()' => alike($code>>.(), $want), '.».()' => alike($code.».(), $want), '.>>.()' => alike($code.>>.(), $want), 'with an argument' => alike($code».(5), $l.map(* + 5).List)) };
law 'an operator made of four others by >>.()', pairs-of(small-ints(:max(9)), (1 .. 9).list), -> $a, $b { sub infix:<+-*/>($a, $b) { ( { $a + $b }, { $a - $b }, { $a * $b }, { $a / $b } )>>.() }; alike((5+-*/2).List, (7, 3, 10, 2.5)) && alike(($a +-*/ $b).List, ($a + $b, $a - $b, $a * $b, $a / $b)) };
law '».<key> takes the value out of each hash', lists-of(strings(:n(30)), :n(60)), -> $l { my @h = $l.list.map({ %(key => $_, other => 1) }); my $want = $l.List;
    ('».<key>' => alike(@h».<key>.List, $want), '>>.<key>' => alike(@h>>.<key>.List, $want), '».{ }' => alike(@h».{'key'}.List, $want), 'a slice' => alike(@h[^(+@h div 2)]>>.<key>.List, $want.head(+@h div 2).List)) };
my class Thing { has $.n; method bar { $!n * 2 }; method i { 42 } };
law 'a method of one\'s own is called on each object', lists-of(small-ints(:max(9)), :n(60)), -> $l { my $things = $l.list.map({ Thing.new(n => $_) }).List; alike($things>>.bar, $l.map(* * 2).List) && alike($things».n, $l.List) && alike($things».i, (42 xx $l).List) };

# Operators of one's own.
sub postfix:<???>($x) { $x * 10 }
sub postfix:<foo>($x) { $x * 100 }
sub postfix:<!>($n) { [*] 1 .. $n }
law 'a postfix operator of one\'s own, on a list', lists-of(small-ints(:max(9)), :n(60)).grep(*.elems).List, -> $l { my @a = $l.list; my $tens = $l.map(* * 10).Array; my $hundreds = $l.map(* * 100).Array;
    ('»???' => alike(@a»???, $tens), '>>???' => alike(@a>>???, $tens), '».???' => alike(@a».???, $tens), '>>.???' => alike(@a>>.???, $tens), '»foo' => alike(@a»foo, $hundreds), '>>foo' => alike(@a>>foo, $hundreds),
     'a word after a dot is a method' => throws-a({ @a».foo.eager }, X::Method::NotFound) && throws-a({ @a>>.foo.eager }, X::Method::NotFound)) };
law 'a postfix operator of one\'s own, on the values of a hash', lists-of((1 .. 8).list, :n(60)), -> $l { my %h = $l.list.map({ "k$_" => $_ }); my %r = %h>>!; equal(+%r, +%h) && alike(%r.keys.sort.List, %h.keys.sort.List) && so(%h.kv.map(-> $k, $v { %r{$k} == (1, 1, 2, 6, 24, 120, 720, 5040, 40320)[$v] }).all || !%h) };
law 'an infix operator of one\'s own, declared where it is used', pairs-of((0 .. 50).list, (0 .. 50).list), -> $a, $b { sub infix:<+++>($a, $b) { ($a + $b) div 2 }; same(10 >>+++<< 14, 12) && same($a >>+++<< $b, ($a + $b) div 2) && alike(($a, $b) »+++» $b, (($a + $b) div 2, $b)) };

done-laws;
