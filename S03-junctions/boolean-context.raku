# Laws behind roast/S03-junctions/boolean-context.t and misc.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @l  = int-lists(:n(150), :max(6));
my @x  = (-5 .. 5).list;
my @lx = pairs-of(@l, @x);
sub count(@a, &f) { +@a.grep(&f) }

# A junction in boolean context is the quantifier over its values.
law 'any(list) == x iff some element is x',  @lx, -> @a, $x { same(so(any(@a) == $x), count(@a, * == $x) > 0) && same(?(any(@a) == $x), count(@a, * == $x) > 0) };
law 'all(list) == x iff every element is x', @lx, -> @a, $x { same(so(all(@a) == $x), count(@a, * == $x) == +@a) };
law 'one(list) == x iff exactly one element is x', @lx, -> @a, $x { same(so(one(@a) == $x), count(@a, * == $x) == 1) };
law 'none(list) == x iff no element is x',   @lx, -> @a, $x { same(so(none(@a) == $x), count(@a, * == $x) == 0) };
law 'the same with an order comparison',     @lx, -> @a, $x { my $n = count(@a, * < $x);
    ('any' => same(so(any(@a) < $x), $n > 0), 'all' => same(so(all(@a) < $x), $n == +@a), 'one' => same(so(one(@a) < $x), $n == 1), 'none' => same(so(none(@a) < $x), $n == 0)) };
law 'a junction of truth values',            lists-of((0, 1, '', 'a', Int, 2.5), :n(100), :max(5)), -> @a { my $n = count(@a, ?*);
    ('any' => same(so(any(@a)), $n > 0), 'all' => same(so(all(@a)), $n == +@a), 'one' => same(so(one(@a)), $n == 1), 'none' => same(so(none(@a)), $n == 0)) };
law 'the empty junctions: all and none are true, any and one false', [1], -> $ { so(all()) && so(none()) && !so(any()) && !so(one()) && so(all() == 5) && !so(any() == 5) };
law 'none is the negation of any',            @lx, -> @a, $x { same(so(none(@a) == $x), !so(any(@a) == $x)) && same(so(none(@a) < $x), !so(any(@a) < $x)) };
law '!= and ne with a junction negate the whole == or eq', @lx, -> @a, $x { same(so(any(@a) != $x), !so(any(@a) == $x)) && same(so(all(@a) != $x), !so(all(@a) == $x)) && same(so(any(@a) ne $x), !so(any(@a) eq $x))
    && same(so($x != any(@a)), !so($x == any(@a))) };
law 'all implies any, and one implies any, for a list that is not empty', @lx.grep(-> ($a, $x) { +$a }).list, -> @a, $x { (!so(all(@a) == $x) || so(any(@a) == $x)) && (!so(one(@a) == $x) || so(any(@a) == $x)) };

# The operator forms.
law 'a | b | c is any, a & b & c is all, a ^ b ^ c is one', triples-of(@x, @x, @x), -> $a, $b, $c { my @v = $a, $b, $c;
    same(so(($a | $b | $c) == 0), so(any(@v) == 0)) && same(so(($a & $b & $c) == 0), so(all(@v) == 0)) && same(so(($a ^ $b ^ $c) == 0), so(one(@v) == 0)) };
law 'the method forms are the functions',    @lx, -> @a, $x { same(so(@a.any == $x), so(any(@a) == $x)) && same(so(@a.all == $x), so(all(@a) == $x)) && same(so(@a.one == $x), so(one(@a) == $x)) && same(so(@a.none == $x), so(none(@a) == $x)) };
law '[|] [&] [^] make the same junctions',   @lx.grep(-> ($a, $x) { +$a }).list, -> @a, $x { same(so(([|] @a) == $x), so(any(@a) == $x)) && same(so(([&] @a) == $x), so(all(@a) == $x)) && same(so(([^] @a) == $x), so(one(@a) == $x)) };
law 'a junction is a Junction, not Any',     @l, -> @a { any(@a) ~~ Junction && all(@a) ~~ Junction && one(@a) ~~ Junction && none(@a) ~~ Junction && any(@a).^name eq 'Junction' && !(Junction ~~ Any) && Junction ~~ Mu };
law 'so and ? and ! collapse a junction to a Bool', @lx, -> @a, $x { so(any(@a) == $x) ~~ Bool && (?(all(@a) == $x)) ~~ Bool && (!(any(@a) == $x)) ~~ Bool && same(!(any(@a) == $x), !so(any(@a) == $x)) };

# In if, while, grep and the like.
law 'if and unless take a junction by its truth', @lx, -> @a, $x { my $r = (any(@a) == $x) ?? 1 !! 0; my $s = 0; if all(@a) > $x { $s = 1 }; my $t = 0; unless none(@a) == $x { $t = 1 };
    equal($r, +so(any(@a) == $x)) && equal($s, +so(all(@a) > $x)) && equal($t, +so(any(@a) == $x)) };
law 'grep with a junction of values keeps those that match any', pairs-of(@l, @l), -> @a, @b { alike(@a.grep(any(@b)).List, @a.grep(-> $v { so @b.first(* == $v).defined }).List)
    && alike(@a.grep(none(@b)).List, @a.grep(-> $v { !@b.first(* == $v).defined }).List) };
law 'x == any(list) is membership, x == all(list) is uniform equality', @lx, -> @a, $x { same(so($x == any(@a)), count(@a, * == $x) > 0) && same(so($x == all(@a)), count(@a, * == $x) == +@a) && same(so($x == none(@a)), count(@a, * == $x) == 0) };
law 'x ~~ any(list) and x ~~ none(list)',    @lx, -> @a, $x { same(so($x ~~ any(@a)), count(@a, * == $x) > 0) && same(so($x ~~ none(@a)), count(@a, * == $x) == 0) && same(so($x ~~ all(@a)), count(@a, * == $x) == +@a) };
law 'string comparisons thread the same way', pairs-of(lists-of(<a b c ab>, :n(60), :max(4)), <a b ab z>), -> @w, $s { same(so(any(@w) eq $s), so @w.first(* eq $s).defined) && same(so(none(@w) eq $s), !@w.first(* eq $s).defined)
    && same(so(one(@w) eq $s), +@w.grep(* eq $s) == 1) };
law 'two junctions: each side is quantified', pairs-of(@l, @l), -> @a, @b {
    ('any == any' => same(so(any(@a) == any(@b)), so @a.first(-> $p { @b.first(* == $p).defined }).defined), 'all < all' => same(so(all(@a) < all(@b)), !@a || !@b || @a.max < @b.min),
     'all == any' => same(so(all(@a) == any(@b)), +@a.grep(-> $p { @b.first(* == $p).defined }) == +@a), 'any < all' => same(so(any(@a) < all(@b)), !@b || (?@a && @a.min < @b.min)),
     'none == any' => same(so(none(@a) == any(@b)), !@a.first(-> $p { @b.first(* == $p).defined }).defined)) };

done-laws;
