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

done-laws;
