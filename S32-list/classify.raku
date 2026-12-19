# Laws behind roast/S32-list/classify.t, classify-list.t, categorize.t and categorize-list.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(200));
my @two   = pairs-of(@lists, @lists);
my @words = lists-of(words-domain(:n(40)).eager.List, :n(120));

# The buckets of a classification as a sorted list of key => List pairs.
sub buckets(%h) { %h.sort(*.key.Str).map({ .key.Str => .value.List }).List }
sub parity($x) { $x %% 2 ?? 'even' !! 'odd' }

# ---- classify ----

law 'classify shares out the list',              @lists, -> @a { my %c = @a.classify(*.abs);
    equal(%c.values.map(*.elems).sum, @a.elems) && alike(%c.values.map(*.Slip).Bag, @a.Bag) };
law 'each bucket holds what maps to its key, in order', @lists, -> @a { my %c := @a.classify(*.abs);
    so %c.pairs.map(-> $p { alike($p.value.List, @a.grep(*.abs == $p.key).List) }).all };
law 'the keys are the values of the block',      @lists, -> @a {
    alike(@a.classify(*.abs).keys.Set, @a.map(*.abs).Set) && equal(@a.classify(*.abs).elems, @a.map(*.abs).unique.elems) };
law 'the keys keep their type',                  @lists, -> @a {
    so @a.classify(*.abs).keys.all ~~ Int and so @a.classify(* > 0).keys.all ~~ Bool and so @a.classify(&parity).keys.all ~~ Str };
law 'no bucket is empty, and each is an Array',  @lists, -> @a { so @a.classify(*.abs).values.map({ $_ ~~ Array && .elems > 0 }).all };
law 'classify by a constant gives one bucket',   @lists, -> @a { alike(buckets(@a.classify({ 'all' })), (@a ?? ('all' => @a.List,) !! ())) };
law 'classify by the element counts the element', @lists, -> @a {
    alike(@a.classify({ $_ }).map({ .key => .value.elems }).Bag, @a.Bag.pairs.Bag) && so @a.classify({ $_ }).pairs.map({ .value.all == .key }).all };
law 'classify of a concatenation appends bucket to bucket', @two, -> @a, @b {
    my %a = @a.classify(&parity); my %b = @b.classify(&parity); my %ab = (|@a, |@b).classify(&parity);
    so <even odd>.map({ alike((%ab{$_} // []).List, (|(%a{$_} // []), |(%b{$_} // [])).List) }).all };
law 'the sub and the method agree',              @lists, -> @a {
    ('classify' => alike(buckets(classify(&parity, @a)), buckets(@a.classify(&parity))),
     'categorize' => alike(buckets(categorize({ parity($_), .abs }, @a)), buckets(@a.categorize({ parity($_), .abs }))),
     'of a slip' => alike(buckets(classify(&parity, |@a)), buckets(@a.classify(&parity))),
     ':as' => alike(buckets(classify(&parity, @a, :as(* * 2))), buckets(@a.classify(&parity, :as(* * 2))))) };
law 'classify :as stores what the block gives',  @lists, -> @a { my %c = @a.classify(&parity); my %d = @a.classify(&parity, :as(* * 10));
    alike(buckets(%d), buckets(%c).map({ .key => .value.map(* * 10).List }).List) };
law 'classify with a hash or an array as the mapper', @lists, -> @a {
    my %names = (-5 .. 5).map({ $_ => ($_ < 0 ?? 'neg' !! 'non') }); my @names = <zero one two three four five>;
    ('hash' => alike(buckets(@a.classify(%names)), buckets(@a.classify({ $_ < 0 ?? 'neg' !! 'non' }))),
     'array' => alike(buckets(@a.map(*.abs).classify(@names)), buckets(@a.map(*.abs).classify({ @names[$_] })))) };
law 'a block that gives a list classifies in levels', @lists, -> @a {
    my %c := @a.classify({ parity($_), $_ < 0 ?? 'neg' !! 'non' });
    ('levels' => so %c.pairs.map(-> $outer { so $outer.value.pairs.map(-> $inner {
            alike($inner.value.List, @a.grep({ parity($_) eq $outer.key && ($_ < 0 ?? 'neg' !! 'non') eq $inner.key }).List) }).all }).all,
     'count' => equal(%c.values.map({ .values.map(*.elems).sum }).sum, @a.elems)) };
law 'classify-list fills a hash as classify does', @lists, -> @a {
    my %h; %h.classify-list(&parity, @a); my %g; %g.classify-list(&parity, |@a);
    alike(buckets(%h), buckets(@a.classify(&parity))) && alike(buckets(%g), buckets(%h)) };
law 'classify-list adds to what is there',       @two, -> @a, @b {
    my %h; %h.classify-list(&parity, @a); %h.classify-list(&parity, @b);
    alike(buckets(%h), buckets((|@a, |@b).classify(&parity))) };
law 'classify :into fills the hash given',       @lists, -> @a { my %h; @a.classify(&parity, :into(%h)); alike(buckets(%h), buckets(@a.classify(&parity))) };
law 'classify-list on a Bag counts the keys',    @lists, -> @a { my $b = BagHash.new; $b.classify-list(*.abs, @a); alike($b.Bag, @a.map(*.abs).Bag) };
law 'classify of strings by length',             @words, -> @a { my %c := @a.classify(*.chars);
    so %c.pairs.map({ .value.all.chars == .key }).all and equal(%c.values.map(*.elems).sum, @a.elems) };

# ---- categorize ----

law 'categorize by one key is classify',         @lists, -> @a { alike(buckets(@a.categorize(&parity)), buckets(@a.classify(&parity))) };
law 'categorize puts an element under each key', @lists, -> @a { my %c := @a.categorize({ parity($_), ($_ < 0 ?? 'neg' !! 'non') });
    ('even' => alike((%c<even> // []).List, @a.grep(* %% 2).List), 'odd' => alike((%c<odd> // []).List, @a.grep(* !%% 2).List),
     'neg' => alike((%c<neg> // []).List, @a.grep(* < 0).List), 'non' => alike((%c<non> // []).List, @a.grep(* >= 0).List),
     'count' => equal(%c.values.map(*.elems).sum, 2 * @a.elems)) };
law 'categorize under no key drops the element', @lists, -> @a { my %c := @a.categorize({ $_ > 0 ?? 'pos' !! Empty });
    alike(buckets(%c), (@a.grep(* > 0) ?? ('pos' => @a.grep(* > 0).List,) !! ())) && equal(@a.categorize({ () }).elems, 0) };
law 'the same key twice stores the element twice', @lists, -> @a { my %c := @a.categorize({ 'k', 'k' });
    alike(buckets(%c), (@a ?? ('k' => @a.map({ |($_, $_) }).List,) !! ())) };
law 'categorize :as stores what the block gives', @lists, -> @a {
    alike(buckets(@a.categorize({ parity($_), 'all' }, :as(-*))), buckets(@a.categorize({ parity($_), 'all' })).map({ .key => .value.map(-*).List }).List) };
law 'categorize-list fills a hash as categorize does', @two, -> @a, @b {
    my %h; %h.categorize-list({ parity($_), .abs }, @a); %h.categorize-list({ parity($_), .abs }, @b);
    alike(buckets(%h), buckets((|@a, |@b).categorize({ parity($_), .abs }))) };
law 'categorize :into fills the hash given',     @lists, -> @a { my %h; @a.categorize({ parity($_), 'all' }, :into(%h));
    alike(buckets(%h), buckets(@a.categorize({ parity($_), 'all' }))) };
law 'the keys of categorize are all the keys the block gave', @lists, -> @a {
    alike(@a.categorize({ .abs, -.abs }).keys.Set, @a.map({ |(.abs, -.abs) }).Set) };

done-laws;
