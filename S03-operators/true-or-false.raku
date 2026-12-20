# Laws behind roast/S03-operators/short-circuit.t, boolean-bitwise.t, ternary.t, not.t, so.t, andthen.t, orelse.t, notandthen.t, context-forcers.t, misc.t, also.t, assign.t and S03-metaops/not.t:
# values whose truth is written beside them. What every operator on truth must give, and which operands it must look at, is read off what is written.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# The value, whether it is true, whether it is defined: 'T' is true, 'F' false, 'U' undefined, and so false.
my @things = (1, 'T'), (0, 'F'), (42, 'T'), (-1, 'T'), (2, 'T'), ('', 'F'), ('x', 'T'), ('a', 'T'), ('This will be true', 'T'), ('yes', 'T'), ('0', 'T'), (True, 'T'), (False, 'F'), (sub { }, 'T'), (Any, 'U'), (Int, 'U'), (Mu, 'U'), (0.0, 'F'), (0e0, 'F'), ((1, 2), 'T'), ((), 'F'), ([], 'F'), (%(a => 1), 'T');
sub is(Mu $got, $want) { same($got, ?$want) }
# The very same value, or Nil, or Empty.
sub the(Mu \got, Mu \want) { (got =:= want || got.WHICH eq want.WHICH) || Mismatch.new(got => got.raku, want => want.raku, how => 'that very value') }

law 'so and ? give the truth, not and ! the opposite, as Bools, however often', @things, -> Mu $x, $t { my $yes = $t eq 'T'; my $no = $t ne 'T'; my Mu $a = $x;
    ('so' => is((so $x), $yes) && is((so $a), $yes), '?' => is(?$x, $yes) && is(?$a, $yes), 'not' => is((not $x), $no) && is((not $a), $no), '!' => is(!$x, $no) && is(!$a, $no), 'so so' => is((so(so $x)), $yes) && is((so(so(so $x))), $yes),
     'not so' => is((not so $x), $no) && is((not so(so $x)), $no), 'not not' => is((not(not $x)), $yes) && is((!(not $x)), $yes) && is((!not(not $x)), $no), 'as a number' => same(+(?$x), $yes ?? 1 !! 0) && same(+(!$x), $yes ?? 0 !! 1), '?^' => is(?^$x, $no)) };
law 'so looks at what is assigned after it', @things, -> Mu $x, $t { my Mu $v; my $r = (so $v = $x); my Mu $w; my $s = (not $w = $x); is($r, $t eq 'T') && is($s, $t ne 'T') && the($v, $x) && the($w, $x) };

# ?& ?| ?^ and the negated && || ^^ against a table of two letters.
my %both = <TT TF FT FF> Z=> (True, False, False, False); my %any = <TT TF FT FF> Z=> (True, True, True, False); my %one = <TT TF FT FF> Z=> (False, True, True, False);
my @pairs = (|(@things.head(18).List X @things.head(18).List).map(-> ($a, $b) { ($a[0], $b[0], "$a[1]$b[1]") }), |((0, 72, 'FT'), (42, 41, 'TT'), (1, False, 'TF'), (3, 12, 'TT'), (3, 13, 'TT'), (13, 3, 'TT'), (42, 24, 'TT'), (2, 3, 'TT'), (0, 42, 'FT'))).List;
law '?&, ?| and ?^ give a Bool by the truth of the two sides', @pairs, -> Mu $a, Mu $b, $t { my $k = $t.trans('U' => 'F'); my Mu $p = $a; $p ?|= $b; my Mu $q = $a; $q ?&= $b; my Mu $r = $a; $r ?^= $b;
    ('?&' => is($a ?& $b, %both{$k}), '?|' => is($a ?| $b, %any{$k}), '?^' => is($a ?^ $b, %one{$k}), 'assigned' => !$a.defined || is($p, %any{$k}) && is($q, %both{$k}) && is($r, %one{$k}), 'S&' => is(?($a S& $b), %both{$k})) };
law '!&&, !|| and !^^ of two Bools', ((True, False, 'TF'), (True, True, 'TT'), (False, False, 'FF'), (False, True, 'FT')).List, -> $a, $b, $k { ('!&&' => is($a !&& $b, !%both{$k}), '!||' => is($a !|| $b, !%any{$k}), '!^^' => is($a !^^ $b, !%one{$k})) };

# Which of the two, or of the three, comes out, and which were looked at. The chain is followed letter by letter.
sub until(@x, @t, $stop) { for @t.keys -> $i { return (@x[$i], $i) if @t[$i] eq $stop.any }; (@x[*-1], @x.end) }
law '&& gives the first false value, || the first true, // the first defined one, or else the last, and no further one is looked at', (|@pairs.map(-> $a { (($a[0], $a[1]), $a[2].comb.List) }), ((0, 0, 1), <F F T>), ((Any, Int, 3), <U U T>), ((1, 2, 3), <T T T>), ((Any, 1, 2), <U T T>), ((1, 0, 2), <T F T>), ((1, Any, 0), <T U F>)).List, -> @x, @t {
    my $seen; my &at = -> $i { $seen = $i; @x[$i] }; my Mu @r; my @n; my &note = -> Mu \v { @r.push: v; @n.push: $seen };
    if @x == 2 { note(at(0) && at(1)); note((at(0) and at(1))); note(at(0) || at(1)); note((at(0) or at(1))); note(at(0) // at(1)); note((at(0) orelse at(1))) }
    else { note(at(0) && at(1) && at(2)); note((at(0) and at(1) and at(2))); note(at(0) || at(1) || at(2)); note((at(0) or at(1) or at(2))); note(at(0) // at(1) // at(2)); note((at(0) orelse at(1) orelse at(2))) }
    my @w = flat ('F U', 'F U', 'T', 'T', 'T F', 'T F').map({ $_ => until(@x, @t, .words.List) }); (<&& and || or // orelse> Z=> @w).map({ my ($v, $i) = .value.value.list; .key => do { my $k = <&& and || or // orelse>.first(.key, :k); the(@r[$k], $v) && same(@n[$k], $i) } }).List };
law '^^ and xor give the only true value, nothing when there are two, and the last when there is none; they look no further than the second true one', (|@pairs.map(-> $a { (($a[0], $a[1]), $a[2].comb.List) }), ((0, False, ''), <F F F>), ((False, '', 0), <F F F>), ((False, 42, ''), <F T F>), ((0, Int, 'plugh'), <F U T>), ((15, 0, 'quux'), <T F T>), (('a', 'b', 0), <T T F>), ((1, 2, 5), <T T T>)).List, -> @x, @t {
    my $seen; my &at = -> $i { $seen = $i; @x[$i] }; my @yes = @t.grep('T', :k); my Mu $want = @yes == 0 ?? @x[*-1] !! @yes == 1 ?? @x[@yes[0]] !! Nil; my $last = @yes > 1 ?? @yes[1] !! @x.end;
    my Mu $a = @x == 2 ?? (at(0) ^^ at(1)) !! (at(0) ^^ at(1) ^^ at(2)); my $n = $seen; my Mu $b = @x == 2 ?? (at(0) xor at(1)) !! (at(0) xor at(1) xor at(2)); my $two = @yes > 1;
    ('^^' => $two ?? is($a.defined, False) !! the($a, $want), 'xor' => $two ?? is($b.defined, False) !! the($b, $want), 'looked at' => same($n, $last) && same($seen, $last)) };
law 'an assignment on the right of a short circuit is made or not', @things, -> Mu $x, $t { my &try-it = -> &c { my $y = 2; c($y); $y }; my &made = -> &c, $when { same(try-it(&c), $when ?? 42 !! 2) };
    ('||' => made(-> $y is raw { $x || ($y = 42) }, $t ne 'T'), 'or' => made(-> $y is raw { $x or $y = 42 }, $t ne 'T'), '&&' => made(-> $y is raw { $x && ($y = 42) }, $t eq 'T'), 'and' => made(-> $y is raw { $x and $y = 42 }, $t eq 'T'), '//' => made(-> $y is raw { $x // ($y = 42) }, $t eq 'U'),
     'orelse' => made(-> $y is raw { $x orelse $y = 42 }, $t eq 'U'), 'andthen' => made(-> $y is raw { $x andthen $y = 42 }, $t ne 'U'), '^^' => made(-> $y is raw { $x ^^ ($y = 42) }, True), 'xor' => made(-> $y is raw { $x xor $y = 42 }, True), 'a third' => made(-> $y is raw { 1 ^^ $x ^^ ($y = 42) }, $t ne 'T')) };
law 'a comparison may be the left side too', ((1, 1), (1, 2), (2, 1)).List, -> $x, $n { my $y = 2; my $same = "$x" eq "$n"; $x == $n || ($y = 42); my $or = $y; $y = 2; $x == $n or $y = 42; my $or2 = $y; $y = 2; $x != $n && ($y = 42); my $and = $y; $y = 2; $x != $n and $y = 42;
    my $w = $same ?? 2 !! 42; ('||' => same($or, $w), 'or' => same($or2, $w), '&&' => same($and, $w), 'and' => same($y, $w)) };
law '&&=, ||=, //= and ^^= keep the variable or take the other side', @pairs.grep({ .[1] !~~ Callable }).List, -> Mu $a, Mu $b, $t { my ($p, $q) = $t.comb; my Mu ($w, $x, $y, $z) = $a, $a, $a, $a; $w &&= $b; $x ||= $b; $y //= $b; $z ^^= $b; my $seen = 0; my Mu $k = $a; $k //= ($seen = 1); my $seen2 = 0; $k = $a; $k ||= ($seen2 = 2);
    ('&&=' => the($w, $p eq 'T' ?? $b !! $a), '||=' => the($x, $p eq 'T' ?? $a !! $b), '//=' => the($y, $p eq 'U' ?? $b !! $a), '^^=' => $t eq 'TT' ?? is($z.defined, False) !! the($z, $p eq 'T' ?? $a !! $b), 'not looked at' => same($seen, $p eq 'U' ?? 1 !! 0) && same($seen2, $p eq 'T' ?? 0 !! 2)) };

# andthen and notandthen. Nothing defined after andthen gives Empty.
law 'andthen goes on after a defined value, notandthen after an undefined one, and either gives Empty when it stops', @pairs, -> Mu $a, Mu $b, $t { my $u = $t.starts-with('U');
    ('andthen' => the(($a andthen $b), $u ?? Empty !! $b), 'notandthen' => the(($a notandthen $b), $u ?? $b !! Empty), 'three' => the(($a andthen $a andthen $b), $u ?? Empty !! $b) && the(($a andthen 2 andthen 3), $u ?? Empty !! 3), 'topic' => $u || the(($a andthen $_), $a), 'after it' => the((($a andthen $b) notandthen 7), $u || $t.ends-with('U') ?? 7 !! Empty)) };
law 'the long names of andthen, orelse and notandthen do the same to the sides of a list', ((42, 70, False), (Int, 42, True), (0, 5, False), ('', 'x', False), (Any, 0, True)).List, -> Mu $a, Mu $b, $u {
    ('andthen' => the(infix:<andthen>([$a, $b]), $u ?? Empty !! $b), 'notandthen' => the(infix:<notandthen>([$a, $b]), $u ?? $b !! Empty), 'orelse' => the(infix:<orelse>([$a, $b]), $u ?? $b !! $a)) };
law 'Empty is not defined to any of them', (42, 0, 'x').List, -> $v { ('andthen' => the((Empty andthen $v), Empty) && the(infix:<andthen>(Empty, $v), Empty), 'notandthen' => the((Empty notandthen $v), $v) && the(infix:<notandthen>(Empty, $v), $v), 'with' => the((do $v with Empty), Empty), 'without' => the((do $v without Empty), $v)) };

# The ternary.
law '?? !! gives the second value or the third, and looks at no other', @things, -> Mu $x, $t { my $seen = ''; my $r = $x ?? do { $seen ~= 'y'; 64 } !! do { $seen ~= 'n'; 'no' }; my $yes = $t eq 'T'; my $foo = ''; $x ?? ($foo = 1) !! ($foo = 2); my $of = 8; $of = $x ?? 10 !! 11; my @a = ($x ?? 2 !! 3, 4 ?? 5 !! 6);
    ('value' => $yes ?? same($r, 64) !! same($r, 'no'), 'looked at' => same-str($seen, $yes ?? 'y' !! 'n'), 'assigned inside' => same($foo, $yes ?? 1 !! 2), 'assigned' => same($of, $yes ?? 10 !! 11), 'in a list' => alike(@a, [$yes ?? 2 !! 3, 5]), 'Bools' => is(($x ?? Bool::True !! Bool::False), $yes)) };
law 'a ternary in the middle of another, and one after it', ([X] (1, 'T', 0, 'F').batch(2), (2, 'T', 0, 'F').batch(2), (5, 'T', 0, 'F').batch(2)).map({ .List }).List, -> $a, $b, $c { my $want = $a[1] eq 'T' ?? ($b[1] eq 'T' ?? 3 !! 4) !! ($c[1] eq 'T' ?? 6 !! 7); same(($a[0] ?? $b[0] ?? 3 !! 4 !! $c[0] ?? 6 !! 7), $want) };
law 'a comparison of strings may be the condition', (('aaa', 'aaa', True), ('aaa', 'bbb', False), ('foobar', 'foobar', True), ('', 'a', False)).List, -> $a, $b, $one { ('product' => same(($a eq $b ?? 8 * 8 !! 9 * 9), $one ?? 64 !! 81), 'both ways' => same(($a ne $b ?? 1 !! 0), $one ?? 0 !! 1)) };

done-laws;
