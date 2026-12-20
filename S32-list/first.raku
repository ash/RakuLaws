# Laws behind roast/S32-list/first.t, first-k.t, first-kv.t, first-p.t, first-v.t,
# first-end.t, first-end-k.t, first-end-kv.t, first-end-p.t and first-end-v.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(250));
my @lk    = (|(([1 .. 10], 1), ([0 .. 9], -1), ([1 .. 10], 0)), |pairs-of(@lists, (-5 .. 5).list)).List;

# Nil when there is nothing, as first gives.
sub head-or-nil($seq) { my @l = $seq.List; @l ?? @l[0] !! Nil }
sub tail-or-nil($seq) { my @l = $seq.List; @l ?? @l[*-1] !! Nil }

law 'first is the head of grep',                 @lk, -> @a, $k { @a.first(* > $k) === head-or-nil(@a.grep(* > $k)) };
law 'first :end is the tail of grep',            @lk, -> @a, $k { @a.first(* > $k, :end) === tail-or-nil(@a.grep(* > $k)) };
law 'first gives Nil when nothing passes',       @lists, -> @a {
    ('first' => @a.first(* > 99) === Nil, ':end' => @a.first(* > 99, :end) === Nil, ':k' => @a.first(* > 99, :k) === Nil,
     ':kv' => @a.first(* > 99, :kv) === Nil, ':p' => @a.first(* > 99, :p) === Nil, ':end :k' => @a.first(* > 99, :end, :k) === Nil) };
law 'first with no test is the first element',   @lists, -> @a {
    ('first' => @a.first === (@a ?? @a[0] !! Nil), 'end' => @a.first(:end) === (@a ?? @a[*-1] !! Nil),
     'True' => @a.first({ True }) === (@a ?? @a[0] !! Nil)) };
law 'first :end is first of the reversed list',  @lk, -> @a, $k { @a.first(* > $k, :end) === @a.reverse.first(* > $k) };
law 'first :v is first',                         @lk, -> @a, $k { @a.first(* > $k, :v) === @a.first(* > $k) && @a.first(* > $k, :end, :v) === @a.first(* > $k, :end) };
law 'first :k is the smallest place that passes', @lk, -> @a, $k {
    ('k' => @a.first(* > $k, :k) === head-or-nil(@a.grep(* > $k, :k)), 'min' => @a.first(* > $k, :k) === ((^@a).grep({ @a[$_] > $k }).min min Inf).&{ $_ == Inf ?? Nil !! $_ },
     'value' => (@a.first(* > $k, :k) // -1).&{ $_ < 0 || @a[$_] === @a.first(* > $k) }) };
law 'first :end :k is the largest place that passes', @lk, -> @a, $k {
    ('k' => @a.first(* > $k, :end, :k) === tail-or-nil(@a.grep(* > $k, :k)),
     'from the other end' => (@a.first(* > $k, :end, :k) // -1).&{ $_ < 0 || $_ == @a.end - @a.reverse.first(* > $k, :k) },
     'not before first' => (@a.first(* > $k, :k) // 0) <= (@a.first(* > $k, :end, :k) // 0)) };
law 'first :p is the first pair that passes',    @lk, -> @a, $k {
    ('p' => alike(@a.first(* > $k, :p), head-or-nil(@a.grep(* > $k, :p))), 'end' => alike(@a.first(* > $k, :end, :p), tail-or-nil(@a.grep(* > $k, :p))),
     'parts' => (@a.first(* > $k, :p) // (0 => 0)).&{ !@a.first(* > $k).defined || (.key === @a.first(* > $k, :k) && .value === @a.first(* > $k)) }) };
law 'first :kv is the place and the value',      @lk, -> @a, $k {
    my $kv := @a.first(* > $k, :kv); my $ekv := @a.first(* > $k, :end, :kv);
    ('kv' => ($kv === Nil ?? @a.first(* > $k) === Nil !! alike($kv.List, (@a.first(* > $k, :k), @a.first(* > $k)))),
     'end' => ($ekv === Nil ?? @a.first(* > $k) === Nil !! alike($ekv.List, (@a.first(* > $k, :end, :k), @a.first(* > $k, :end))))) };
law 'the sub and the method agree',              @lk, -> @a, $k {
    ('first' => first(* > $k, @a) === @a.first(* > $k), ':end' => first(* > $k, @a, :end) === @a.first(* > $k, :end),
     ':k' => first(* > $k, @a, :k) === @a.first(* > $k, :k), ':end :k' => first(* > $k, @a, :end, :k) === @a.first(* > $k, :end, :k),
     ':p' => alike(first(* > $k, @a, :p), @a.first(* > $k, :p)), ':kv' => alike(first(* > $k, @a, :kv), @a.first(* > $k, :kv)),
     'of a slip' => first(* > $k, |@a) === @a.first(* > $k)) };
law 'first smartmatches a value, a type, a junction', @lk.grep({ !.[0].grep(* > 5) }).List, -> @a, $k {
    ('value' => @a.first($k) === (@a.grep(* == $k) ?? $k !! Nil), 'value :k' => @a.first($k, :k) === head-or-nil((^@a).grep({ @a[$_] == $k })),
     'type' => @a.first(Int) === (@a ?? @a[0] !! Nil), 'no such type' => @a.first(Str) === Nil,
     'junction' => @a.first($k | $k + 1) === head-or-nil(@a.grep({ $_ == $k || $_ == $k + 1 })),
     'range :end' => @a.first($k .. 5, :end) === tail-or-nil(@a.grep(* >= $k))) };
law 'what first finds passes, and nothing before it does', @lk, -> @a, $k {
    my $i = @a.first(* > $k, :k); $i.defined ?? (@a[$i] > $k && so @a.head($i).all <= $k) !! so @a.all <= $k };
law 'what first :end finds passes, and nothing after it does', @lk, -> @a, $k {
    my $i = @a.first(* > $k, :end, :k); $i.defined ?? (@a[$i] > $k && so @a.skip($i + 1).all <= $k) !! so @a.all <= $k };
law 'first stops at what it finds',              @lk, -> @a, $k {
    my $seen = 0; @a.first({ $seen++; $_ > $k }); equal($seen, (@a.first(* > $k, :k) // @a.end) + 1) };
law 'first :end starts from the end',            @lk, -> @a, $k {
    my $seen = 0; @a.first({ $seen++; $_ > $k }, :end); equal($seen, @a.elems - (@a.first(* > $k, :end, :k) // 0)) };
law 'first of a range and of one value',         pairs-of((-9 .. 9).list, (-9 .. 9).list), -> $a, $b {
    ('range' => ($a .. $b).first(* %% 4) === head-or-nil(($a .. $b).grep(* %% 4)), 'range :end' => ($a .. $b).first(* %% 4, :end) === tail-or-nil(($a .. $b).grep(* %% 4)),
     'one value' => $a.first(* > $b) === ($a > $b ?? $a !! Nil)) };
law 'a false adverb is no adverb',               @lk, -> @a, $k {
    @a.first(* > $k, :!k) === @a.first(* > $k) && @a.first(* > $k, :!end) === @a.first(* > $k) && @a.first(* > $k, :!p) === @a.first(* > $k) };

# ---- every kind of matcher, under every adverb ----

# A matcher goes with the lists it is asked of: each is tried on every element by ~~.
my @matching = (|((4 .. 6), (4 ..^ 6), (4 ^.. 6), (4 ^..^ 7), 4).map(-> $m { slip(|lists-of((1 .. 10).list, :n(8), :max(10)).map({ ($_, $m.raku => $m) }), ([1 .. 10], $m.raku => $m)) }).eager,
    |(Str, Int, Rat, Num, Cool, Any).map(-> $m { slip(|lists-of((1, 2, 'Hello', 3/4, 4e0, 'x', [5]).list, :n(8)).map({ ($_, $m.^name => $m) }), ([1, 2, 'Hello', 3/4, 4e0], $m.^name => $m)) }).eager,
    |(/o/, /ob/, /l.*o/, /^P/).map(-> $m { slip(|lists-of(<Philosopher Goblet Prince x>, :n(8)).map({ ($_, $m.raku => $m) }), ([<Philosopher Goblet Prince>], $m.raku => $m)) }).eager,
    |(('b', 'c'), ('e', 'd'), ('a', 'd')).map(-> $w { slip(|lists-of(<a b c d e>, :n(8)).map({ ($_, "any$w.raku()" => any(|$w)) }), ([<a b c b a>], "any$w.raku()" => any(|$w))) }).eager,
    |lists-of((True, False, Int, 1, 'True', Bool).list, :n(30)).map({ ($_, 'Bool' => Bool) }).eager).List;
sub places(@a, Mu $m) { my @at; for ^@a { @at.push($_) if @a[$_] ~~ $m }; @at }
# What to expect from the place of the element, or from no place at all.
my @shapes = (\(), -> $i, \v { v }), (\(:k), -> $i, \v { $i }), (\(:kv), -> $i, \v { ($i, v) }), (\(:p), -> $i, \v { $i => v }), (\(:v), -> $i, \v { v });
sub asked(@a, $i, &call) { @shapes.map(-> ($adverb, &shape) { my $got := call($adverb); "{$adverb.raku}" => ($i.defined ?? alike($got, shape($i, @a[$i]<>)) !! $got =:= Nil || Mismatch.new(:$got, want => Nil)) }) }
sub good(*@parts) { my @bad = @parts.grep(!*.value); @bad ?? @bad.head(3).List !! True }

law 'first with a range, type, regex or junction, under each adverb, from either end', @matching, -> $x { my @a := $x[0]; my Mu $m := $x[1].value; my @at = places(@a, $m); my $f = @at ?? @at[0] !! Int; my $e = @at ?? @at[*-1] !! Int;
    good(asked(@a, $f, -> $c { @a.first($m, |$c) }), asked(@a, $f, -> $c { first($m, @a, |$c) }), asked(@a, $f, -> $c { first($m, |@a, |$c) }),
        asked(@a, $e, -> $c { @a.first($m, :end, |$c) }).map({ "end {.key}" => .value }), asked(@a, $e, -> $c { first($m, @a, :end, |$c) }).map({ "sub end {.key}" => .value })) };
law 'first with no matcher, under each adverb, names one of the ends', (|@lists.head(80), |lists-of(<a b c>, :n(40))), -> @a { my $f = @a ?? 0 !! Int; my $e = @a ?? @a.end !! Int;
    good(asked(@a, $f, -> $c { @a.first(|$c) }), asked(@a, $e, -> $c { @a.first(:end, |$c) }).map({ "end {.key}" => .value })) };
law 'first of one value that is not a list: place 0, or nothing', pairs-of((3, 5, 'a3', 2.5, 0, True).list, (3 => 3, '/3/' => /3/, '2|3' => (2|3), 'Int' => Int, '0 .. 3' => 0 .. 3).list, :n(80)), -> $v, $by { my Mu $m := $by.value; my $i = ($v ~~ $m) ?? 0 !! Int;
    $v ~~ Str && $m ~~ Range || good(asked([$v], $i, -> $c { $v.first($m, |$c) }), asked([$v], $i, -> $c { $v.first(:end, $m, |$c) }), asked([$v], 0, -> $c { $v.first(|$c) }), asked([$v], 0, -> $c { $v.first(:end, |$c) })) };
law 'two of :k, :kv and :p at once are refused', (|@lists.grep(*.elems).head(30), <a b c>), -> @a {
    good((\(:k, :kv), \(:k, :p), \(:p, :kv)).map(-> $c { "{$c.raku}" => throws-a({ @a.first(|$c) }, X::Adverb), "end {$c.raku}" => throws-a({ @a.first(:end, |$c) }, X::Adverb) })) };
law 'first with True or False as the matcher is refused: it was an expression', (|(|((True, False) X (\(), \(:k), \(:kv), \(:p), \(:v))).map({ ((1, 2, 3), |$_) })), |triples-of(@lists.grep(*.elems).list, (True, False).list, (\(), \(:k), \(:kv), \(:p), \(:v)).list, :n(60))).List, -> @a, $bool, $c {
    ('method' => throws-a({ @a.first($bool, |$c) }, X::Match::Bool), 'sub' => throws-a({ first($bool, @a, |$c) }, X::Match::Bool), 'sub of a list' => throws-a({ first($bool, |@a, |$c) }, X::Match::Bool),
     'end' => throws-a({ @a.first($bool, :end, |$c) }, X::Match::Bool), 'sub end' => throws-a({ first($bool, @a, :end, |$c) }, X::Match::Bool)) };
law 'under any adverb the test runs up to the element found and no further', (|(|(\(:k), \(:kv), \(:p), \(:v)).map({ |(((1, 2, 3, 4, 5, 6, 7, 8, 9, 10), 0, $_), ((1, 2, 3, 4, 5, 1), 1, $_)) })), |triples-of(@lists, (-5 .. 5).list, (\(:k), \(:kv), \(:p), \(:v)).list)).List, -> @a, $k, $c { my $n = 0; my &test = sub (Int $x) { $n++; $x > $k };
    @a.first(&test, |$c); my $front = $n; $n = 0; @a.first(&test, :end, |$c); my @at = places(@a, * > $k);
    ('front' => equal($front, @at ?? @at[0] + 1 !! @a.elems), 'end' => equal($n, @at ?? @a.elems - @at[*-1] !! @a.elems)) };
law 'a false :k, :kv or :p is no adverb; a false :v is refused', @lk, -> @a, $k {
    (':!kv' => @a.first(* > $k, :!kv) === @a.first(* > $k), ':end :!kv' => @a.first(* > $k, :end, :!kv) === @a.first(* > $k, :end), ':end :!k' => @a.first(* > $k, :end, :!k) === @a.first(* > $k, :end),
     ':end :!p' => @a.first(* > $k, :end, :!p) === @a.first(* > $k, :end), ':!v' => !@a || throws-a({ @a.first(Int, :!v) }), ':end :!v' => !@a || throws-a({ @a.first(Int, :end, :!v) })) };
law 'what first gives is the element itself, which can be changed there', @lk, -> @a, $k { my @b = @a; my @c = @a; my @at = places(@a, * > $k);
    !@at || do { @b.first(* > $k).++; try @c.first(* > $k, :end) = 99; my @x = @a; @x[@at[0]]++; my @y = @a; @y[@at[*-1]] = 99; ('first' => alike(@b, @x), 'from the end, or refused' => @c eqv @a || alike(@c, @y)) } };

done-laws;
