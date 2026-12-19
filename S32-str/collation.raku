# Laws behind roast/S32-str/Collation.t and CollationTest_NON_IGNORABLE-0.t to -3.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @letters = flat 'a' .. 'z';
my @lower = flat 'a', 'b', 'ab', 'aa', 'z', 'zebra', 'apple', (^80).map({ (^(1 + rnd(6))).map({ one-of(@letters) }).join });
my @mixed = flat @lower.head(40), @lower.head(40).map(*.uc), @lower.map(*.tc).head(40), 'é', 'e', 'É', 'ö', 'o', 'z', 'ø', 'ṫ', 't', 'ß', 'ss', 'Ж', 'ж', 'λ', '1', '2', '10', '9', 'a1', 'a b', 'a-b', '', ' ';
my @two = pairs-of(@mixed, @mixed);

# unicmp, the order of the Unicode Collation Algorithm
law 'unicmp answers with an Order',          @two, -> $x, $y { ($x unicmp $y) ~~ Order };
law 'a string is Same as itself',            @mixed, -> $x { ($x unicmp $x) === Same };
law 'only equal strings are Same',           @two, -> $x, $y { (($x unicmp $y) === Same) == ($x eq $y) };
law 'unicmp the other way round is the opposite', @two, -> $x, $y {
    my %opposite = Less => More, Same => Same, More => Less; ($y unicmp $x) === %opposite{$x unicmp $y} };
law 'unicmp is transitive',                  triples-of(@mixed, @mixed, @mixed), -> $x, $y, $z {
    !(($x unicmp $y) === Less && ($y unicmp $z) === Less) || ($x unicmp $z) === Less };
law 'lower-case ASCII words are ordered as leg orders them', pairs-of(@lower, @lower), -> $x, $y { ($x unicmp $y) === ($x leg $y) };
law 'letters come first, case after: words that differ in more than case are ordered as their lower case', pairs-of(@mixed.grep(/^ <[a..zA..Z]>+ $/), @mixed.grep(/^ <[a..zA..Z]>+ $/)), -> $x, $y {
    $x.lc eq $y.lc || ($x unicmp $y) === ($x.lc leg $y.lc) };
law 'a lower-case word is before the same word in upper case', @lower, -> $x {
    ($x unicmp $x.uc) === Less && ($x unicmp $x.tc) === Less && ($x.tc unicmp $x.uc) === ($x.chars > 1 ?? Less !! Same) };
law 'a letter is before the same letter with an accent, and both before the next letter', ('a' => 'á', 'e' => 'é', 'o' => 'ö', 't' => 'ṫ', 'n' => 'ñ', 'u' => 'ü'), -> $p {
    my $next = ($p.key.ord + 1).chr;
    ($p.key unicmp $p.value) === Less && ($p.value unicmp $next) === Less && ($p.value.uc unicmp $next) === Less && ($p.key.uc unicmp $p.value) === Less };
law 'digits are before letters, and a prefix before the longer word', pairs-of(@lower, ('0' .. '9')), -> $x, $d {
    ($d unicmp $x) === Less && ($x unicmp $x ~ 'a') === Less && ($x unicmp $x ~ $d) === Less };
law 'what is before stays before when the same text follows both', triples-of(@lower, @lower, @lower), -> $x, $y, $z {
    ($z ~ $x unicmp $z ~ $y) === ($x unicmp $y) };

# coll is unicmp under $*COLLATION, and collate sorts by it
law 'coll with the default collation is unicmp', @two, -> $x, $y { ($x coll $y) === ($x unicmp $y) };
law 'collate is sort by unicmp',             lists-of(@mixed), -> @l {
    alike(@l.collate.List, @l.sort(&[unicmp]).List) };
law 'collate gives the same elements in order', lists-of(@mixed), -> @l { my @c = @l.collate;
    ('same' => alike(@c.sort.List, @l.sort.List), 'ordered' => so (1 ..^ @c.elems).map({ (@c[$_ - 1] unicmp @c[$_]) !=== More }).all) };
law 'collate is idempotent and does not depend on the order given', lists-of(@mixed), -> @l {
    alike(@l.collate.collate.List, @l.collate.List) && alike(@l.reverse.collate.List, @l.collate.List) };
law 'the order of the conformance test: each of these is at or before the next', (
        (0x19B7, 0x198F, 0x62), (0x19BA, 0x198F, 0x21), (0x19BA, 0x198F, 0x3F), (0x19BA, 0x198F, 0x61), (0x19BA, 0x198F, 0x41), (0x19BA, 0x198F, 0x62),
        (0x1990, 0x21), (0x19B5, 0x1990, 0x21), (0x19B5, 0x1990, 0x3F), (0x19B5, 0x1990, 0x61), (0x19B5, 0x1990, 0x41), (0x19B5, 0x1990, 0x62),
        (0x19B6, 0x1990, 0x21), (0x19B6, 0x1990, 0x3F), (0x19B6, 0x1990, 0x61), (0x19B6, 0x1990, 0x41), (0x19B6, 0x1990, 0x62),
    ).rotor(2 => -1).map(*.List), -> $a, $b { (Uni.new(|$a).Str unicmp Uni.new(|$b).Str) !=== More };

# The levels of a Collation
my @levels = (-1, 0, 1);
law 'a Collation remembers the levels it is set to', (@levels X @levels X @levels X @levels).map(*.List), -> $p, $s, $t, $q {
    my $c = Collation.new; $c.set(primary => $p, secondary => $s, tertiary => $t, quaternary => $q);
    equal($c.primary, $p) && equal($c.secondary, $s) && equal($c.tertiary, $t) && equal($c.quaternary, $q) };
law 'a new Collation has every level on',    (1,), -> $ { my $c = Collation.new;
    equal($c.primary, 1) && equal($c.secondary, 1) && equal($c.tertiary, 1) && equal($c.quaternary, 1) };
law 'without the tertiary level case does not count', @lower, -> $x {
    my $*COLLATION = Collation.new; $*COLLATION.set(:!tertiary, :!quaternary);
    ($x coll $x.uc) === Same && ($x.tc coll $x) === Same };
law 'with the tertiary level reversed upper case comes first', @lower, -> $x {
    my $*COLLATION = Collation.new; $*COLLATION.set(tertiary => -1);
    ($x coll $x.uc) === More };
law 'with the primary level reversed the order of different letters is reversed', pairs-of(@lower, @lower), -> $x, $y {
    my $default = $x unicmp $y;
    my $*COLLATION = Collation.new; $*COLLATION.set(primary => -1);
    my %opposite = Less => More, Same => Same, More => Less;
    $x eq $y || $x.starts-with($y) || $y.starts-with($x) || ($x coll $y) === %opposite{$default} };
law 'with every level off everything is Same and collate keeps the order given', lists-of(@mixed.grep(*.chars)), -> @l {
    my $*COLLATION = Collation.new; $*COLLATION.set(:primary(0), :secondary(0), :tertiary(0), :quaternary(0));
    alike(@l.collate.List, @l.List) && (!@l || (@l[0] coll @l[*-1]) === Same) };
law 'with only the quaternary level, reversed, collate is sort backwards', lists-of(@lower), -> @l {
    my $*COLLATION = Collation.new; $*COLLATION.set(:primary(0), :secondary(0), :tertiary(0), :quaternary(-1));
    alike(@l.collate.List, @l.sort.reverse.List) };

table 'unicmp', pairs-of(@mixed, @mixed, :n(300)), -> $x, $y { $x unicmp $y };
table 'collate', lists-of(@mixed, :n(60)), -> @l { @l.collate.List };

done-laws;
