# Laws behind roast/S32-list/unique.t, squish.t and repeated.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(250));
my @words = lists-of(<a b c A B C aa>, :n(120));
my @two   = pairs-of(@lists, @lists);

# ---- unique ----

law 'unique has no value twice',                 @lists, -> @a { equal(@a.unique.elems, @a.Set.elems) && alike(@a.unique.Set, @a.Set) };
law 'unique is idempotent',                      @lists, -> @a { alike(@a.unique.unique.List, @a.unique.List) };
law 'unique keeps the first of each, in order',  @lists, -> @a {
    alike(@a.unique.List, @a.pairs.grep({ @a.first(.value, :k) == .key }).map(*.value).List) };
law 'the sub and the method agree',              @lists, -> @a {
    ('unique' => alike(unique(@a).List, @a.unique.List), 'squish' => alike(squish(@a).List, @a.squish.List),
     'repeated' => alike(repeated(@a).List, @a.repeated.List), ':as' => alike(unique(@a, :as(*.abs)).List, @a.unique(:as(*.abs)).List),
     'of a slip' => alike(unique(|@a).List, @a.unique.List)) };
law 'unique gives a Seq',                        @lists, -> @a { @a.unique ~~ Seq && @a.squish ~~ Seq && @a.repeated ~~ Seq };
law 'unique of a concatenation',                 @two, -> @a, @b { alike((|@a, |@b).unique.List, (|@a.unique, |@b.unique).unique.List) };
law 'unique of a sorted list is sorted',         @lists, -> @a { ?([<] @a.sort.unique) };
law 'unique :as compares what the block gives',  @lists, -> @a {
    ('keys' => alike(@a.unique(:as(*.abs)).map(*.abs).List, @a.map(*.abs).unique.List),
     'elements' => so @a.unique(:as(*.abs)).all == @a.any,
     'first of each' => alike(@a.unique(:as(*.abs)).List, @a.pairs.grep({ @a.first(*.abs == .value.abs, :k) == .key }).map(*.value).List)) };
law 'unique :with compares with the block',      @lists, -> @a {
    ('==' => alike(@a.unique(:with(&[==])).List, @a.unique.List),
     'abs' => alike(@a.unique(:with({ $^a.abs == $^b.abs })).List, @a.unique(:as(*.abs)).List),
     'all equal' => alike(@a.unique(:with(-> $, $ { True })).List, @a.head(1).List),
     'none equal' => alike(@a.unique(:with(-> $, $ { False })).List, @a.List)) };
law 'unique :as with :with',                     @lists, -> @a {
    alike(@a.unique(:as(*.abs), :with(&[==])).List, @a.unique(:as(*.abs)).List) };
law 'unique tells 1 from "1"',                   @lists, -> @a { my @m = |@a, |@a.map(~*);
    equal(@m.unique.elems, 2 * @a.unique.elems) && equal(@m.unique(:as(~*)).elems, @a.unique.elems) };
law 'unique of strings is by case, :as(&lc) is not', @words, -> @a {
    alike(@a.unique(:as(&lc)).map(&lc).List, @a.map(&lc).unique.List) && @a.unique.elems >= @a.unique(:as(&lc)).elems };

# ---- squish ----

law 'squish leaves no two neighbours equal',     @lists, -> @a { so @a.squish.rotor(2 => -1).map({ .[0] !=== .[1] }).all };
law 'squish is idempotent',                      @lists, -> @a { alike(@a.squish.squish.List, @a.squish.List) };
law 'squish keeps an element when it differs from the one before', @lists, -> @a {
    alike(@a.squish.List, @a.pairs.grep({ .key == 0 || @a[.key - 1] !=== .value }).map(*.value).List) };
law 'squish of a sorted list is unique of it',   @lists, -> @a { alike(@a.sort.squish.List, @a.sort.unique.List) };
law 'unique after squish is unique',             @lists, -> @a { alike(@a.squish.unique.List, @a.unique.List) && @a.unique.elems <= @a.squish.elems <= @a.elems };
law 'squish of repeats is one of each',          @lists, -> @a { alike(@a.map({ |($_ xx 3) }).squish.List, @a.squish.List) };
law 'squish :as and :with',                      @lists, -> @a {
    ('as' => alike(@a.squish(:as(*.abs)).List, @a.pairs.grep({ .key == 0 || @a[.key - 1].abs != .value.abs }).map(*.value).List),
     'with' => alike(@a.squish(:with({ $^a.abs == $^b.abs })).List, @a.squish(:as(*.abs)).List),
     '==' => alike(@a.squish(:with(&[==])).List, @a.squish.List)) };

# ---- repeated ----

law 'unique and repeated share out the list',    @lists, -> @a {
    equal(@a.unique.elems + @a.repeated.elems, @a.elems) && alike((|@a.unique, |@a.repeated).Bag, @a.Bag) };
law 'repeated keeps every element but the first of each, in order', @lists, -> @a {
    alike(@a.repeated.List, @a.pairs.grep({ @a.first(.value, :k) != .key }).map(*.value).List) };
law 'repeated of a list without repeats is empty', @lists, -> @a { alike(@a.unique.repeated.List, ()) };
law 'the repeated values are those that occur more than once', @lists, -> @a {
    alike(@a.repeated.Set, @a.Bag.grep(*.value > 1).map(*.key).Set) };
law 'repeated :as and :with',                    @lists, -> @a {
    ('as' => alike(@a.repeated(:as(*.abs)).List, @a.pairs.grep({ @a.first(*.abs == .value.abs, :k) != .key }).map(*.value).List),
     'with' => alike(@a.repeated(:with({ $^a.abs == $^b.abs })).List, @a.repeated(:as(*.abs)).List),
     'count' => equal(@a.unique(:as(*.abs)).elems + @a.repeated(:as(*.abs)).elems, @a.elems)) };

table 'unique-mixed', lists-of((1, '1', 1.0, 1e0, 'a', 'A', True, Int, Nil, <1>), :n(60), :max(6)), -> @a { @a.unique.List };
table 'squish-mixed', lists-of((1, '1', 1.0, 1e0, 'a', 'A', True, Int, <1>), :n(60), :max(6)), -> @a { @a.squish.List };

# ---- every form, on every kind of element ----

# The three worked out by hand: the keys are compared in the order they came.
sub by-hand($how, @a, &as, &with) {
    my @keys = @a.map({ as($_) }).map(*.item); my @out;
    for ^@a -> $i { my $before = $how eq 'squish' ?? ($i && with(@keys[$i - 1], @keys[$i])) !! ?(^$i).first({ with(@keys[$_], @keys[$i]) }).defined; @out.push(@a[$i]) if $how eq 'repeated' ?? $before !! !$before }
    @out.List
}
my class Blank { method Str { '' } }; my $blank = Blank.new; my $run = [1 .. 4];
# Elements, and the ways to compare them that suit them: a Capture for the call, and what it means.
my @styles = (\(), \(:as(*.abs)), \(:with(&[==])), \(:as(*.abs), :with(&[==]))).List;
my @texts  = (\(), \(:as(&lc)), \(:with(&[eq])), \(:as(*.substr(0, 1)), :with(&[eq]))).List;
my @deep   = (\(:with(&[eqv])), \(:as(*.self), :with(&[eqv])), \(:as({ lc(.Str) }), :with(&[eqv]))).List;
my @plain  = (\(), \(:as({ $_ })), \(:with(&[===])), \(:as({ $_ }), :with(&[===]))).List;
my @calls  = |pairs-of(lists-of((-3 .. 3).list, :n(60)), @styles, :n(60)), |pairs-of(lists-of(<a A b B aa bb Bb>, :n(60)), @texts, :n(60)),
    |pairs-of(lists-of((${ :a<1> }, ${ :b<1> }, ${ :A<1> }).list, :n(40)), @deep, :n(40)), |pairs-of(lists-of(($(1, 2, 3), $(1, 2), $(1, 3), $(1, '2')).list, :n(40)), @deep, :n(40)),
    |pairs-of(lists-of((1, '1', 1.0, 1e0, <1>, True, Any, Int, '', $blank, Blank.new, $run, $run.WHICH, Nil).map(*.item).List, :n(120)), @plain, :n(120));
my @three = ('unique', &unique, -> \v, $c { v .= unique(|$c) }), ('squish', &squish, -> \v, $c { v .= squish(|$c) }), ('repeated', &repeated, -> \v, $c { v .= repeated(|$c) });

law 'unique, squish and repeated as a method, as a sub and in place', @calls, -> ($l, $c) { my @a = $l.list; my &as = $c.hash<as> // { $_ }; my &with = $c.hash<with> // &[===];
    my @parts = @three.map(-> ($how, &call, &place) { my $want = by-hand($how, @a, &as, &with); my @b = @a; my $given = place(@b, $c).List; my $s = @a.List; place($s, $c); my %h = foo => @a.List; place(%h<foo>, $c);
        |("$how method" => alike(@a."$how"(|$c).List, $want), "$how sub" => alike(call(@a, |$c).List, $want), "$how sub of arguments" => @a.elems == 1 || alike(call(|@a.map(*.item), |$c).List, $want),
          "$how in place" => alike(@b, $want.Array), "$how in place gives" => alike($given, $want), "$how in place, a scalar" => alike($s.List, $want), "$how in place, in a hash" => alike(%h<foo>.List, $want)) });
    my @bad = @parts.grep(!*.value); @bad ?? @bad.head(3).List !! True };
law 'one value that is not a list, or a list of one', (42, 'a', '', 0, 2.5, Any, Int).list, -> \v { ('unique' => alike(v.unique.List, (v,)) && alike((v,).unique.List, (v,)), 'squish' => alike(v.squish, (v,).Seq) && alike((v,).squish, (v,).Seq), 'repeated' => alike(v.repeated.List, ()) && alike((v,).repeated.List, ())) };
law 'unique and squish of a list without an end are lazy, and give what is asked for', (|((1, 3),), |pairs-of((1 .. 9).list, (0 .. 9).list, :n(60))).List, -> $k, $n {
    ('lazy' => squish(1 .. Inf).is-lazy === True && (1 .. *).map(* div $k).squish.is-lazy === True, 'squish' => equal(squish(1 .. Inf)[$n], $n + 1) && alike((0 .. *).map(* div $k).squish.head($n).List, (^$n).List), 'unique' => alike((0 .. *).map(* div $k).unique.head($n).List, (^$n).List)) };
law 'a key that is a Seq can be compared more than once', lists-of(([1], ['1'], [4], [1, 2], ['1', 2], []).map(*.item).List, :n(80)), -> @a { alike(@a.unique(:as(*.map(~*)), :with(&[eqv])).List, @a.unique(:as({ .map(~*).List }), :with(&[eqv])).List) && alike(@a.unique(:as(*.map(&[~])), :with(&[eqv])).List, @a.unique(:as(*.join('|'))).List) };

# How often squish calls what it is given, and with what.
sub watched(@a, $as, &read) { my (@as, @with); my &a = { @as.push($_); $_ }; my &w = { @with.push("$^a $^b"); $^a + 1 == $^b }; my $s = $as ?? @a.squish(:as(&a), :with(&w)) !! @a.squish(:with(&w)); my $got = read($s, @as, @with); ($got, @as, @with) }
law 'squish asks :as once for each element and :with once for each two neighbours, in order', (|(((1, 2, 3, 2, 1, 0), True), ((1, 2, 3, 2, 1, 0), False), ((1,), True), ((1,), False)), |pairs-of(lists-of((0 .. 4).list, :n(80)), (True, False).list, :n(120))).List, -> @a, $as { my ($got, $keys, $pairs) = watched(@a, $as, -> $s, | { $s.List });
    ('result' => alike($got, by-hand('squish', @a, { $_ }, { $^a + 1 == $^b })), 'with' => alike($pairs.Bag, @a.rotor(2 => -1).map(*.Str).Bag), 'as' => !$as || ($keys.Bag eqv @a.Bag) || (@a < 2 && $keys <= @a)) };
law 'squish read by pull-one asks no more than it must by then', (|(((1, 2, 3, 2, 1, 0), True), ((1, 2, 3, 2, 1, 0), False)), |pairs-of(lists-of((0 .. 4).list, :n(80)).grep(*.elems > 1).list, (True, False).list, :n(120))).List, -> @a, $as { my @at = (^@a).grep({ !$_ || @a[$_ - 1] + 1 != @a[$_] }); my @seen;
    my ($got, $keys, $pairs) = watched(@a, $as, -> $s, @k, @w { my $i := $s.iterator; my @l = $i.pull-one; @seen.push: (+@k, +@w); if @at > 1 { @l.push($i.pull-one); @seen.push: (+@k, +@w) }; $i.push-all(@l); @l.List });
    ('result' => alike($got, @a[@at].List), 'first' => @seen[0][1] == 0 && @seen[0][0] <= 1, 'second' => @at < 2 || (equal(@seen[1][1], @at[1]) && (!$as || equal(@seen[1][0], @at[1] + 1))), 'all' => alike($pairs.Bag, @a.rotor(2 => -1).map(*.Str).Bag) && (!$as || $keys.Bag eqv @a.Bag)) };

done-laws;
