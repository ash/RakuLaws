# Laws behind roast/S17-supply/*.t: Roast's own supplies, each tapped with the pool as the scheduler and with the
# current thread as the scheduler. Every law asks the same of each: is it a Supply, is it live or not, does tap
# give a Tap, is it done, and are these the values, of these types, in this order.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my $pool = $*SCHEDULER;
my %case;
my %names{Str};
my $group;
# &make gives a Supply, or a Supply with the code that feeds it.
sub case(Str $name, &make, @want, Bool :$live = False, Bool :$sort = False) { %names{$group}.push: $name; %case{$name} = { :&make, :@want, :$live, :$sort } }
# Live suppliers: 0 => 'x' lets the first emit 'x', and a 0 alone tells it that it is done.
sub fed(&chain, *@steps) { my @s = Supplier.new xx &chain.count; (chain(|@s.map(*.Supply)), { for @steps { when Pair { @s[.key].emit: .value }; default { @s[$_].done } } }) }
sub looked-at($name) {
    my %c := %case{$name};
    my @parts;
    for 'pool' => $pool, 'current thread' => CurrentThreadScheduler.new -> $p {
        my $made = do { my $*SCHEDULER = $p.value; %c<make>() };
        my ($s, &feed) = $made ~~ Supply ?? ($made, { ; }) !! |$made;
        my @got; my $tap; my $end = Promise.new;
        { my $*SCHEDULER = $p.value; $tap = $s.tap: { @got.push: $_ }, done => { $end.keep }, quit => { $end.break: $_ }; feed() }
        await Promise.anyof($end, Promise.in(5)) unless $end;
        @got .= sort if %c<sort>;
        my $on = " on the {$p.key}";
        @parts.append: "Supply$on" => $s ~~ Supply, "live$on" => same($s.live, %c<live>), "Tap$on" => $tap.isa(Tap), "done$on" => $end.status === Kept, "values$on" => alike(@got, [|%c<want>]);
    }
    @parts.List
}
sub cases($g) { $group = $g; %names{$g} = [] }
my &from = -> |c { Supply.from-list(|c) };
my &ten = { Supply.from-list(1 .. 10) };
my &five = { Supply.from-list(1 .. 5) };

cases 'pieces';
case 'batch(:elems(5))', { from(1 .. 14).batch(:elems(5)) }, [(1,2,3,4,5), (6,7,8,9,10), (11,12,13,14)];
case 'batch(:elems(1))', { ten.batch(:elems(1)) }, [(1 .. 10).map({ ($_,) })];
for \(3 => -2), \(3 => -2, :!partial) -> $c { case "rotor of five {$c.raku}", { five.rotor(|$c) }, [[1,2,3], [2,3,4], [3,4,5]] }
case 'rotor(3 => -2, :partial)', { five.rotor(3 => -2, :partial) }, [[1,2,3], [2,3,4], [3,4,5], [4,5]];
for \(3 => 0), \(3), \(3 => 0, :!partial), \(3, :!partial) -> $c { case "rotor {$c.raku}", { ten.rotor(|$c) }, [[1,2,3], [4,5,6], [7,8,9]] }
for \(3 => 0, :partial), \(3, :partial) -> $c { case "rotor {$c.raku}", { ten.rotor(|$c) }, [[1,2,3], [4,5,6], [7,8,9], [10]] }
for \(3 => 1), \(3 => 1, :!partial) -> $c { case "rotor {$c.raku}", { ten.rotor(|$c) }, [[1,2,3], [5,6,7]] }
case 'rotor(3 => 1, :partial)', { ten.rotor(3 => 1, :partial) }, [[1,2,3], [5,6,7], [9,10]];
for \(3 => 1, 2 => -1), \(3 => 1, 2 => -1, :!partial) -> $c { case "rotor {$c.raku}", { ten.rotor(|$c) }, [[1,2,3], [5,6], [6,7,8]] }
case 'rotor(3 => 1, 2 => -1, :partial)', { ten.rotor(3 => 1, 2 => -1, :partial) }, [[1,2,3], [5,6], [6,7,8], [10]];
case 'flat', { from([1,2], [3,4,5]).flat }, [1 .. 5];
law 'batch, rotor and flat',                   %names<pieces>, &looked-at;

cases 'texts';
my @old = <old dog jumpso>;
for \(), \(1), \(0), \(-1) -> $c { case "comb {$c.raku}", { from(@old).comb(|$c) }, [<o l d d o g j u m p s o>] }
for \(2), \(/../) -> $c { case "comb {$c.raku}", { from(@old).comb(|$c) }, [<ol dd og ju mp so>] }
for \(2, 2), \(/../, 2) -> $c { case "comb {$c.raku}", { from(@old).comb(|$c) }, [<ol dd>] }
for \(5), \(5, 10) -> $c { case "comb {$c.raku}", { from(@old).comb(|$c) }, [<olddo gjump so>] }
for \(/.**5/), \(/.**5/, 10), \(/.**5/, :!match), \(/.**5/, 10, :!match) -> $c { case "comb {$c.raku}", { from(@old).comb(|$c) }, [<olddo gjump>] }
case 'comb(20)', { from(@old).comb(20) }, ['olddogjumpso'];
for \("o"), \("o", Inf), \("o", *) -> $c { case "comb {$c.raku}", { from(@old).comb(|$c) }, [<o o o>] }
for \("aa"), \(/aa/) -> $c { case "comb aa {$c.raku}", { from(<aaba aabaa aabaaa>).comb(|$c) }, ['aa' xx 5] }
for \('z'), \(/.**20/), \(/.**20/, :!match) -> $c { case "comb {$c.raku}", { from(@old).comb(|$c) }, [] }
my @over = <old dog jumpso oover the foxo>;
my @cut = '', 'ldd', 'gjumps', '', '', 'verthef', 'x', '';
for 'o', /o/ -> $o {
    for \(), \(Inf), \(*), \('Inf'), \(10), \('10'), \(:!skip-empty) -> $c { case "split {$o.raku} {$c.raku}", { from(@over).split($o, |$c) }, @cut }
    for -Inf, -1, 0, '-Inf', '-1', '0' -> $n { case "split {$o.raku} {$n.raku}", { from(@over).split($o, $n) }, [] }
    for \(3), \(3, :!skip-empty) -> $c { case "split {$o.raku} {$c.raku}", { from(@over).split($o, |$c) }, @cut.head(3).Array }
    case "split {$o.raku}, 3, :skip-empty", { from(@over).split($o, 3, :skip-empty) }, [<ldd gjumps verthef>];
    case "split {$o.raku}, :skip-empty", { from(@over).split($o, :skip-empty) }, [<ldd gjumps verthef x>];
}
for "\n", "\r", "\r\n", 'mixed' -> $end {
    my @lines = <a b c d e>.kv.map(-> $i, $l { $l ~ ($end eq 'mixed' ?? ("\n", "\r", "\r\n", "\r", "\n")[$i] !! $end) });
    case "lines ending in {$end.raku}", { from(@lines).lines }, [<a b c d e>];
    case "lines(:!chomp) ending in {$end.raku}", { from(@lines).lines(:!chomp) }, @lines;
}
my @chunks = "a\nb\r", "\nc\rd\n", "\ne", "eee";
case 'lines of chunks', { fed *.lines, |@chunks.map({ 0 => $_ }), 0 }, ['a', 'b', 'c', 'd', '', 'eeee'];
case 'lines(:!chomp) of chunks', { fed *.lines(:!chomp), |@chunks.map({ 0 => $_ }), 0 }, ["a\n", "b\r\n", "c\r", "d\n", "\n", "eeee"];
case 'words of words', { from(<a bb ccc dddd eeeee>).words }, ['abbcccddddeeeee'];
case 'words of chunks', { fed *.words, |("   a b c", "c d ", " e", "eee", "   ", " fff  ").map({ 0 => $_ }), 0 }, [<a b cc d eeee fff>];
my @codes = (100,111,103), (106,117,109,112,115), (111,118,101,114), (116,104,101), (108,97,122,121), (102,111,120);
for \(), \('utf8') -> $c { case "encode {$c.raku}", { from(<dog jumps over the lazy fox>).encode(|$c) }, [@codes.map({ utf8.new($_) })] }
case "encode('utf16')", { from(<dog jumps over the lazy fox>).encode('utf16') }, [@codes.map({ utf16.new($_) })];
my @with-crlf = (100,111,103), (106,117,109,112,115), (111,118,101,114,13), (10,116,104,101), (108,97,122,121), (102,111,120);
# decode keeps back the last character of each piece, as the next piece may add to it.
my @decoded = 'do', 'gjump', 'sover', "\r\nth", 'elaz', 'yfo', 'x';
for \(), \('utf8') -> $c { case "decode {$c.raku}", { from(|@with-crlf.map({ utf8.new($_) })).decode(|$c) }, @decoded }
case "decode('utf16')", { from(|@with-crlf.map({ utf16.new($_) })).decode('utf16') }, @decoded;
case 'decode joins CR and LF', { from(utf8.new(13), utf8.new(10)).decode }, ["\r\n"];
law 'comb, split, lines, words, encode and decode', %names<texts>, &looked-at;

cases 'choice';
my @nums = 1, 2, 3, 4, 5;
for \(* < 4), \(* < 4, :!end), \(), \(:!end) -> $c { case "first {$c.raku} {$++}", { Supply.from-list(@nums).first(|$c) }, [1] }
case 'first(* < 4, :end)', { Supply.from-list(@nums).first(* < 4, :end) }, [3];
case 'first(:end)', { Supply.from-list(@nums).first(:end) }, [5];
case 'grep(* > 5)', { ten.grep(* > 5) }, [6, 7, 8, 9, 10];
case 'grep(Int)', { from(flat(1 .. 10, 'a' .. 'z')).grep(Int) }, [1 .. 10];
case 'grep(/<[a..e]>/)', { from('a' .. 'z').grep(/<[a..e]>/) }, ['a' .. 'e'];
case 'grep(/foo/).grep(/bar/)', { from(<foo bar foobar>).grep(/foo/).grep(/bar/) }, ['foobar'];
for (\(), [1]), (\(0), []), (\(-10), []), (\(5), [1 .. 5]), (\(15), [1 .. 10]), (\(*), [1 .. 10]), (\(Inf), [1 .. 10]), (\(*-3), [1 .. 7]), (\(*-15), []) -> ($c, @want) { case "head {$c.raku} {$++}", { ten.head(|$c) }, @want }
for (\(), [10]), (\(5), [6 .. 10]), (\(15), [1 .. 10]), (\(*), [1 .. 10]), (\(Inf), [1 .. 10]), (\(*-3), [4 .. 10]), (\(*-13), []) -> ($c, @want) { case "tail {$c.raku} {$++}", { ten.tail(|$c) }, @want }
for (\(), [2 .. 10]), (\(5), [6 .. 10]), (\(15), []) -> ($c, @want) { case "skip {$c.raku}", { ten.skip(|$c) }, @want }
my &alike-lc = { $^a.lc eq $^b.lc };
my @twice = 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10;
case 'unique', { from(flat(1 .. 10, 1 .. 10)).unique }, [1 .. 10];
case 'unique(:as)', { ten.unique(:as(* div 2)) }, [1, 2, 4, 6, 8, 10];
case 'unique(:with)', { from(<a A B b c C>).unique(:with(&alike-lc)) }, [<a B c>];
case 'unique(:as, :with)', { from(<a AA B bb cc C>).unique(:as(*.substr(0, 1)), :with(&alike-lc)) }, [<a B cc>];
case 'squish', { from(flat(1 .. 10, 1 .. 10)).squish }, [|(1 .. 10), |(1 .. 10)];
case 'squish of doubles', { Supply.from-list(@twice).squish }, [1 .. 10];
case 'squish(:as)', { ten.squish(:as(* div 2)) }, [1, 2, 4, 6, 8, 10];
case 'squish(:with)', { from(<a A B b c C A>).squish(:with(&alike-lc)) }, [<a B c A>];
case 'squish(:as, :with)', { from(<a AA B bb cc C AA>).squish(:as(*.substr(0, 1)), :with(&alike-lc)) }, [<a B cc AA>];
case 'squish(:with) always the same', { from(<a>).squish(:with(-> $a, $b { 1 })) }, [<a>];
case 'squish(:as) always the same', { from(<a>).squish(:as({ 1 })) }, [<a>];
case 'repeated', { from(flat(1 .. 10, 1 .. 10)).repeated }, [1 .. 10];
case 'repeated of doubles', { Supply.from-list(@twice).repeated }, [2 .. 9];
case 'repeated(:as)', { ten.repeated(:as(* div 2)) }, [3, 5, 7, 9];
case 'repeated(:with)', { from(<a A B b c C A>).repeated(:with(&alike-lc)) }, [<A b C A>];
case 'repeated(:as, :with)', { from(<a AA B bb cc C AA>).repeated(:as(*.substr(0, 1).lc), :with({ $^a eq $^b })) }, [<AA bb C AA>];
case 'repeated(:with) always the same', { from(<a>).repeated(:with(-> $a, $b { 1 })) }, [];
case 'repeated(:as) always the same', { from(<a>).repeated(:as({ 1 })) }, [];
law 'first, grep, head, tail, skip, unique, squish and repeated', %names<choice>, &looked-at;

cases 'whole';
my &special = { $^a.lc cmp $^b.lc || $^b cmp $^a };
case 'sort numbers', { from(10 ... 1).sort }, [1 .. 10];
case 'sort strings', { from('z' ... 'a').sort }, ['a' .. 'z'];
case 'sort(comparison)', { from(flat('a' .. 'd', 'A' .. 'D')).sort(&special) }, [<a A b B c C d D>];
case 'collate numbers', { from(10 ... 1).collate }, [1, 10, 2, 3, 4, 5, 6, 7, 8, 9];
case 'collate strings', { from('z' ... 'a').collate }, ['a' .. 'z'];
case 'collate mixed case', { from(flat('a' .. 'd', 'A' .. 'D')).collate }, [<a A b B c C d D>];
case 'reverse', { ten.reverse }, [10 ... 1];
for (\(), [2,3,4,5,1]), (\(3), [4,5,1,2,3]), (\(8), [4,5,1,2,3]), (\(-3), [3,4,5,1,2]), (\(0), [1,2,3,4,5]) -> ($c, @want) { case "rotate {$c.raku}", { five.rotate(|$c) }, @want }
case 'grab({ .reverse })', { ten.grab({ .reverse }) }, [10 ... 1];
case 'grab({ [min] $_ })', { ten.grab({ [min] $_ }) }, [1];
case 'map(* * 5)', { ten.map(* * 5) }, [5, 10 ... 50];
case 'map({ [$_] })', { five.map({ [$_] }) }, [[1], [2], [3], [4], [5]];
case 'map({ .reverse.Str })', { from([1,2], [3,4,5]).map({ .reverse.Str }) }, ['2 1', '5 4 3'];
case 'elems', { from(42 .. 51).elems }, [1 .. 10];
case 'max, going up', { ten.max }, [1 .. 10];
case 'max, going down', { from(10 ... 1).max }, [10];
case 'max(*.uc), going up', { from(flat('a' .. 'e', 'A' .. 'E')).max(*.uc) }, [<a b c d e>];
case 'max(*.lc), going down', { from(flat('E' ... 'A', 'e' ... 'a')).max(*.lc) }, ['E'];
case 'min, going up', { ten.min }, [1];
case 'min, going down', { from(10 ... 1).min }, [10 ... 1];
case 'min(*.uc), going up', { from(flat('a' .. 'e', 'A' .. 'E')).min(*.uc) }, ['a'];
case 'min(*.lc), going down', { from(flat('E' ... 'A', 'e' ... 'a')).min(*.lc) }, [<E D C B A>];
case 'minmax, going up', { five.minmax }, [1 .. 1, 1 .. 2, 1 .. 3, 1 .. 4, 1 .. 5];
case 'minmax, going down', { from(5 ... 1).minmax }, [5 .. 5, 4 .. 5, 3 .. 5, 2 .. 5, 1 .. 5];
case 'minmax(*.uc), going up', { from(flat('a' .. 'e', 'A' .. 'E')).minmax(*.uc) }, [<a b c d e>.map({ 'a' .. $_ })];
case 'minmax(*.lc), going down', { from(reverse(flat 'a' .. 'e', 'A' .. 'E')).minmax(*.lc) }, [<E D C B A>.map({ $_ .. 'E' })];
case 'produce(+)', { five.produce({ $^a + $^b }) }, [1, 3, 6, 10, 15];
case 'produce of one value', { from(42).produce({ $^a * $^b }) }, [42];
case 'produce(~)', { from('a' .. 'e').produce(&infix:<~>) }, [<a ab abc abcd abcde>];
case 'reduce(+)', { five.reduce({ $^a + $^b }) }, [15];
case 'reduce of one value', { from(42).reduce({ $^a * $^b }) }, [42];
case 'reduce(~)', { from('a' .. 'e').reduce(&infix:<~>) }, [<abcde>];
my @counts = { a => 1, b => 2 }, { c => 42, b => 2 }, { a => 12, e => 10 };
my @sums = { a => 1, b => 2 }, (a => 1, b => 4, c => 42).Bag, (a => 13, b => 4, c => 42, e => 10).Bag;
case 'produce((+))', { fed *.produce(&infix:<(+)>), |@counts.map({ 0 => $_ }), 0 }, @sums;
case 'reduce((+))', { fed *.reduce(&infix:<(+)>), |@counts.map({ 0 => $_ }), 0 }, [@sums.tail];
law 'sort, collate, reverse, rotate, grab, map, elems, max, min, minmax, produce and reduce', %names<whole>, &looked-at;

cases 'several';
case 'from-list', { ten }, [1 .. 10];
case 'Range.Supply', { (1 .. 10).Supply }, [1 .. 10];
case 'List.Supply', { (1, 2, 3, 4, 5, 6, 7, 8, 9, 10).Supply }, [1 .. 10];
case 'Str.Supply', { 'food'.Supply }, ['food'];
case 'on-demand', { Supply.on-demand(-> \s { s.emit($_) for 1 .. 10; s.done }) }, [1 .. 10];
case 'delayed(0)', { ten.delayed(0) }, [1 .. 10];
case 'stable(0)', { ten.stable(0) }, [1 .. 10];
case 'do', { ten.do({ $++ }) }, [1 .. 10];
case 'a Supplier', { fed { $^s }, 0 => 1, 0 => 2, 0 => 3, 0 }, [1, 2, 3], :live;
case 'schedule-on', { fed *.schedule-on(CurrentThreadScheduler.new), 0 => 1, 0 => 2, 0 => 3, 0 }, [1, 2, 3], :live;
case 'a.merge(b)', { fed { $^a.merge($^b) }, 0 => 1, 0 => 2, 1 => 'a', 0 => 3, 0, 1 => 'b', 1 }, [1, 2, 'a', 3, 'b'];
case 'merge of three', { Supply.merge(from(1 .. 5), from(6 .. 10), from(11 .. 15)) }, [1 .. 15], :sort;
case 'merge of one', { Supply.merge(ten) }, [1 .. 10];
case 'a.zip(b, :with(~))', { fed { $^a.zip($^b, :with(&infix:<~>)) }, 0 => 1, 0 => 2, 1 => 'a', 1 => 'b', 1 => 'c', 0, 1 }, [<1a 2b>];
case 'zip of three', { Supply.zip(from('a' .. 'e'), from('f' .. 'k'), from('l' .. 'p')) }, [<a f l>, <b g m>, <c h n>, <d i o>, <e j p>];
case 'zip of one', { Supply.zip(ten) }, [1 .. 10];
case 'a.zip-latest(b)', { fed { $^a.zip-latest($^b) }, 0 => val('1'), 0 => val('2'), 1 => 'a', 1 => 'b', 1 => 'c', 0 => val('3'), 0, 1 => val('d'), 1 }, [(<2 a>), (<2 b>), (<2 c>), (<3 c>), (<3 d>)];
my @three-ways = 1 => 'a', 0 => 'a', 2 => 'a', 2 => 'b', 1 => 'b', 0 => 'b', 0, 1 => 'c', 2 => 'c', 1, 2 => 'd', 2;
case 'zip-latest of three, :with(~)', { fed { Supply.zip-latest($^a, $^b, $^c, :with(&infix:<~>)) }, |(0, 0, 1, 0).map({ $_ => 'ignored' }), |@three-ways }, [<aaa aab abb bbb bcb bcc bcd>];
case 'zip-latest of three, :with(~), :initial', { fed { Supply.zip-latest($^a, $^b, $^c, :with(&infix:<~>), :initial(<x y z>)) }, |@three-ways }, [<xaz aaz aaa aab abb bbb bcb bcc bcd>];
case 'zip-latest of one', { Supply.zip-latest(ten) }, [1 .. 10];
law 'making, merging and zipping supplies',    %names<several>, &looked-at;

done-laws;
