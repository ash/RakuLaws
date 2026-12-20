# Laws behind roast/S02-types/quanthash.t, and the parts of baghash.t and mixhash.t on hashes of them: Set, Bag, Mix
# and their Hash twins with a type for their keys.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @fixed   = (Set, Bag, Mix).List;
my @mutable = (SetHash, BagHash, MixHash).List;
my @all     = (|@fixed, |@mutable).List;
my @texts   = lists-of((|words-domain(:n(20)), 'a', 'b', 'c').List, :n(30), :max(5));
my @numbers = (|int-lists(:n(30)), (1, 2, 4)).List;

law 'made from a list, with or without a type for the keys, it has the items as its keys', pairs-of(@all, @texts, :n(150)), -> $T, $l { my $P = $T.^parameterize(Str); my $plain = $T.new(|$l); my $typed = $P.new(|$l); my @want = $l.unique.sort;
    alike($plain.keys.sort.List, @want.List) && alike($typed.keys.sort.List, @want.List) && $typed ~~ $T && $typed.WHAT === $P };
law 'keyof is the type of the keys, Mu when none was given', pairs-of(@all, (Str, Int, Int(), Date(), Any).List), -> $T, $K { $T.keyof =:= Mu && $T.^parameterize($K).keyof === $K };
law 'a coercion type for the keys coerces what it is made from', pairs-of(@all, @numbers, :n(120)), -> $T, $l { my $P = $T.^parameterize(Int()); my $q = $P.new(|$l.map(~*)); alike($q.keys.sort.List, $l.unique.sort.List) && so($q.keys.map({ .WHAT === Int }).all) };
law 'a coercion to Date for the keys',   pairs-of(@all, (1 .. 28).list, :n(60)), -> $T, $d { my $P = $T.^parameterize(Date()); my $date = Date.new(2026, 5, $d); alike($P.new($date.Str).keys.head, $date) };
law 'what cannot be coerced to a key throws, and what is of the wrong type too', @all, -> $T { throws-a({ $T.^parameterize(Int()).new(<a b c>) }, X::Str::Numeric) && throws-a({ $T.^parameterize(Date()).new(<a b c>) }, X::Temporal::InvalidFormat) && throws-a({ $T.^parameterize(Str).new(42, 43) }) };
law 'an empty one is of the type it was made from', pairs-of(@all, (Str, Int(), Date()).List), -> $T, $K { my $P = $T.^parameterize($K); my %q := $P.new; %q.isa($P) && %q.WHAT === $P && equal(%q.elems, 0) };
law 'a fixed one refuses assignment, good key or bad, and stays empty', pairs-of(@fixed, ('a', 42, '42', 'zz').List), -> $T, $k { my %s := $T.^parameterize(Str).new; my %i := $T.^parameterize(Int()).new; my $num = $k ~~ Int || ?($k ~~ /^\d+$/);
    ('Str' => throws-a({ %s{~$k} = 1 }, X::Assignment::RO), 'Int()' => throws-a({ %i{$k} = 1 }, X::Assignment::RO), 'nothing there' => !%s{~$k} && equal(%s.elems, 0) && equal(%i.elems, 0), 'reading a bad key' => $num ?? !%i{$k} !! throws-a({ %i{$k} }, X::Str::Numeric)) };
law 'a mutable one takes a key, coerced to its type, and finds it either way', pairs-of(@mutable, (0, 1, 42, 666, -5).List), -> $T, $k { my %i := $T.^parameterize(Int()).new; my %s := $T.^parameterize(Str).new; %s{"k$k"} = 1; %i{$k} = 1; %i{~($k + 1)} = 1;
    ('Str' => ?%s{"k$k"} && !%s{"z$k"}, 'by Int' => ?%i{$k} && ?%i{$k + 1}, 'by text' => ?%i{~$k} && ?%i{~($k + 1)}, 'keys are Ints' => alike(%i.keys.sort.List, ($k, $k + 1)), 'others' => !%i{$k + 2}) };
law 'setting every value to 0 takes the keys away', pairs-of(@mutable, @numbers, :n(90)), -> $T, $l { my %i := $T.^parameterize(Int()).new(|$l); $_ = 0 for %i.values; my %j := $T.new(|$l); %j.values.map({ $_ = 0 }).sink; equal(%i.elems, 0) && equal(%j.elems, 0) };
law 'a hash of BagHash or of MixHash knows the type of its values', (1,), -> $ { my %b of BagHash; my %m of MixHash; my %s of SetHash; same-str(%b.of.raku, 'BagHash') && same-str(%m.of.raku, 'MixHash') && same-str(%s.of.raku, 'SetHash') && %b.of === BagHash && %m.of === MixHash };

done-laws;
