# Laws behind roast/S12-enums/basic.t, thorough.t, misc.t, non-int.t, anonymous.t, pseudo-functional.t and as-role.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

enum Day <Sun Mon Tue Wed Thu Fri Sat>;
enum Gap (A1 => 1, B1 => 2, C1 => 2, D1 => 30, 'E1', F1 => -4, 'G1');       # pairs, repeats, and names that count on
enum Word (red => 'r', green => 'g', blue => 'b');
enum Single <Alone>;

my @days = Day.enums.sort(*.value).map(*.key).map({ Day::{$_} }).List;
my @gaps = (A1, B1, C1, D1, E1, F1, G1);
my @members = flat @days, @gaps, Alone;

# One member.
law 'a member is its value as a number, its key as a string', @members, -> $m {
    ('.value' => equal($m.value, +$m), 'Int' => same($m.Int, $m.value), '.key' => same-str($m.key, ~$m), 'pair' => alike($m.pair, $m.key => $m.value), 'kv' => alike($m.kv, ($m.key, $m.value)), 'gist' => same-str($m.gist, $m.key), 'in a string' => same-str("<$m>", "<{$m.key}>")) };
law 'a member is of its enum, and of the value type', @members, -> $m { my \e = $m.WHAT;
    ('type' => e === (Day, Gap, Single).first({ $_.^name eq $m.^name }), 'is it' => $m ~~ e, 'Int' => $m ~~ Int, 'defined' => $m.defined && !e.defined, 'Enumeration' => $m ~~ Enumeration, 'does' => $m.does(e)) };
law '.raku is Enum::key and evaluates to the member', @members, -> $m { same-str($m.raku, $m.^name ~ '::' ~ $m.key) && (EVAL $m.raku) === $m };
law 'the members are found by name in the package', @members, -> $m { $m.WHAT.WHO{$m.key} === $m && ::("{$m.^name}::{$m.key}") === $m };
law 'a member is truthy when its value is',         @members, -> $m { ?$m === ?$m.value };

# The enum and its members.
law '.enums maps every key to its value',           (Day, Gap, Single), -> \e { my @own = @members.grep(* ~~ e); my %map = e.enums;
    ('type' => e.enums ~~ Map, 'pairs' => alike(%map, %(@own.map({ .key => .value }))), 'count' => equal(e.enums.elems, @own.elems), 'keys' => alike(e.keys.sort.List, @own.map(*.key).sort.List), 'values' => alike(e.values.sort.List, @own.map(*.value).sort.List),
     'kv' => equal(e.kv.elems, 2 * @own), 'pairs method' => alike(e.pairs.sort.List, @own.map({ .key => .value }).sort.List)) };
law 'calling the enum with a value gives a member of that value', @members, -> $m { my \e = $m.WHAT; my $got = e.($m.value); equal($got.value, $m.value) && $got ~~ e };
law 'calling the enum with one of its members gives that member', @members, -> $m { my \e = $m.WHAT; e.($m) === $m };
law 'calling the enum with a value it does not have is a Failure', (7 .. 20).list, -> $n { my $e = exception-of({ Day($n) }); $e ~~ X::Enum::NoValue && $e.value == $n && $e.type === Day };
law 'the enum called twice is the enum called once', (0 .. 6).list, -> $n { Day($n) === @days[$n] && Day(Day($n)) === Day($n) };
law 'an enum cannot be instantiated',               (Day, Gap, Word), -> \e { throws-a({ e.new }, X::Constructor::BadType) };
law 'an enum takes exactly its members as a type',  (flat @members, 0, 1, 2, 'Mon', True, red), -> $x { my $own = $x ~~ Enumeration && $x.^name eq 'Day'; my sub f(Day $d) { 1 };
    ('smartmatch' => ($x ~~ Day) === $own, 'variable' => ?(try { my Day $d = $x; 1 }) === $own, 'parameter' => ?(try f($x)) === $own) };

# Order and arithmetic.
law 'members compare and calculate as their values', pairs-of(@days, @days), -> $a, $b { my ($x, $y) = $a.value, $b.value;
    ('==' => ($a == $b) === ($x == $y), '<' => ($a < $b) === ($x < $y), '<=>' => ($a <=> $b) === ($x <=> $y), 'cmp' => ($a cmp $b) === ($x cmp $y), '+' => same($a + $b, $x + $y), '*' => same($a * $b, $x * $y), '===' => ($a === $b) === ($x == $y), 'eqv' => ($a eqv $b) === ($x == $y),
     'eq' => ($a eq $b) === ($a.key eq $b.key), 'max' => max($a, $b) === ($x >= $y ?? $a !! $b)) };
law 'members of one value and two names are different members', pairs-of(@gaps, @gaps), -> $a, $b { ($a === $b) === ($a.key eq $b.key) && ($a == $b) === ($a.value == $b.value) };
law 'succ and pred walk the declaration and stop at the ends', (@days, @gaps, (Alone,)).map({ my @e = $_.list; |(^@e).map(-> $i { (@e[$i], @e[($i - 1) max 0], @e[($i + 1) min @e.end]) }) }).List, -> $m, $pred, $succ { ('pred' => $m.pred === $pred, 'succ' => $m.succ === $succ) };
law '.=succ and .=pred move a typed variable along the enum', (^6).list, -> $i { my Day $d = @days[$i]; $d .= succ; my $up = $d; $d .= pred; $up === @days[$i + 1] && $d === @days[$i] };
law 'members sort by value',                        lists-of(@days, :n(60)), -> $l { alike($l.sort.map(*.value).List, $l.map(*.value).sort.List) && alike($l.sort(*.key).map(*.key).List, $l.map(*.key).sort.List) };
law 'a range of members is a range of their values', pairs-of(@days, @days, :n(60)), -> $a, $b { ($a .. $b) ~~ Range && alike(($a .. $b).map(*.Int).List, ($a.value .. $b.value).List) };
law 'given/when, hash keys and subscripts by member', @days, -> $d { my @names = <a b c d e f g>; my %h = $d => 1; my $hit = do given $d { when Sun { 'Sun' }; when Mon { 'Mon' }; when Tue { 'Tue' }; default { 'later' } };
    ('when' => same-str($hit, $d.value < 3 ?? $d.key !! 'later'), 'subscript' => same-str(@names[$d], @names[$d.value]), 'hash key' => %h{$d.key} == 1) };
law 'a member smart-matches itself and not the others', pairs-of(@days, @days), -> $a, $b { ($a ~~ $b) === ($a === $b) && !$a.ACCEPTS(Day) };

# Strings as values.
law 'an enum of strings: Str and value are the value, key the name', (red, green, blue), -> $m { my %w = Word.enums; same-str($m.value, %w{$m.key}) && same-str($m.Str, $m.value) && $m ~~ Str && $m ~~ Word && Word($m.value) === $m && $m.raku eq "Word::{$m.key}" };
law 'an enum of two types, or of values not of its type, is refused', [1], -> $ { throws-a({ EVAL 'my enum Mixed (a => 1, b => "bar")' }) && throws-a({ EVAL 'my Str enum Strs (a => 1)' }) };
law 'an enum declared Cool may hold numbers and strings', pairs-of((0 .. 20).list, <x bar z9>, :n(20)), -> $n, $s {
    my @got = EVAL "my Cool enum Both (a => $n, b => '$s'); (a.value, b.value)"; ('number' => same(@got[0], $n), 'string' => same-str(@got[1], $s)) };

# Enums from generated source: names without a value count on from the one before, with .succ.
my @decls = (^30).map(-> $ { my $n = 1 + rnd(6); my $next = 0; (^$n).map(-> $i { my $given = !rnd(3); my $v = $given ?? rnd(40) - 10 !! $next; $next = $v + 1; ("m$i", $v, $given) }).List }).List;
law 'a name without a value is one more than the name before it', @decls, -> $d { my $source = $d.map(-> ($k, $v, $given) { $given ?? "$k => $v" !! "'$k'" }).join(', '); my %got = EVAL "my enum E ($source,); E.enums";
    alike(%got, %($d.map({ $_[0] => $_[1] }))) };
law 'a list of words is numbered from 0, also when the list is computed', (1 .. 20).list, -> $n { my %got = EVAL "my enum E ({ '"k" X~ ^' ~ $n }); E.enums"; my %anon = EVAL "enum < { (^$n).map({ "w$_" }).join(' ') } >"; alike(%got, %((^$n).map({ "k$_" => $_ }))) && alike(%anon, %((^$n).map({ "w$_" => $_ }))) };
law 'values count on from a string as .succ does',  <a x az z9 file1>, -> $s { my %got = EVAL "my enum E (first => '$s', 'second', 'third'); E.enums"; same-str(%got<second>, $s.succ) && same-str(%got<third>, $s.succ.succ) };
law 'an anonymous enum is a Map of names to numbers', [1], -> $ { my $e = enum < ook! ook. ook? >; my %e = enum :: < foo bar baz >; $e ~~ Map && alike($e.Hash, { 'ook!' => 0, 'ook.' => 1, 'ook?' => 2 }) && alike(%e, { foo => 0, bar => 1, baz => 2 }) };

# Mixed into other values.
law 'a value but a member: still the value, and of the enum', pairs-of((flat small-ints(:max(5)), 'text', 2.5, ''), @days), -> $v, $d { my $x = $v but $d;
    ('value' => $v ~~ Str ?? same-str($x, $v) !! equal($x, $v), 'does' => $x.does(Day) && $x ~~ Day, 'the member' => $x ~~ $d, 'another' => !($x ~~ @days[($d.value + 1) % 7]), 'accessor' => $x.Day === $d, 'original' => $v !~~ Day) };
class Box { }
law 'each member is a method that tells whether it is the one', pairs-of(@days, @days), -> $d, $e { my $x = Box.new but Day($d); ?$x."{$e.key}"() === ($d === $e) && $x.Day === $d };
law 'does mixes a member in place',                @days, -> $d { my $x = Box.new does $d; $x ~~ Box && $x.Day === $d };
class Dated does Day { }
law 'a class can do an enum: the attribute is set by new', pairs-of(@days, @days), -> $d, $e { my $y = Dated.new(Day => $d); $y.Day === $d && ?$y."{$e.key}"() === ($d === $e) };

done-laws;
