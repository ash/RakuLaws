# Laws behind roast/S17-supply/zip.t and zip-latest.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my @two = pairs-of(@lists, @lists, :n(150));
my @three = triples-of(@lists, @lists, @lists, :n(150));

# In which order two or three live sources emit: each number is the source whose turn it is.
my @turns = lists-of((0, 1));
my @turns3 = lists-of((0, 1, 2), :max(12));

# Feeds live suppliers in the given order, each with 10, 11, 12 ... or 20, 21, 22 ..., then ends them.
sub played(@turns, $sources, &combine) {
    my @s = Supplier.new xx $sources;
    my @next = (^$sources).map({ ($_ + 1) * 10 });
    emitted combine(|@s.map(*.Supply)), { @s[$_].emit(@next[$_]++) for @turns; .done for @s }
}
# The latest value of each source after each turn, by the same numbering; @first is there from the start.
sub latest(@turns, @first) {
    my @have = @first;
    my @next = (1 .. @first).map(* * 10);
    @turns.map(-> $t { @have[$t] = @next[$t]++; @have.join(' ') }).eager
}
my &words = { .map(*.Str).join(' ') };

law 'zip is the list zip',                     @two, -> @a, @b {
    alike [emitted(Supply.from-list(@a).zip(Supply.from-list(@b))).map(*.List)], [(@a Z @b).map(*.List)] };
law 'zip of three is the list zip',            @three, -> @a, @b, @c {
    alike [emitted(Supply.zip(|(@a, @b, @c).map({ Supply.from-list(@$_) }))).map(*.List)], [(@a Z @b Z @c).map(*.List)] };
law 'zip(:with) is zip and then the operator', @two, -> @a, @b {
    alike emitted(Supply.from-list(@a).zip(Supply.from-list(@b), :with(&[+]))), [@a Z+ @b] };
law 'zip does not depend on whose turn it is', @turns, -> @t {
    my ($x, $y) = @t.grep(0).elems, @t.grep(1).elems;
    alike [played(@t, 2, { Supply.zip($^a, $^b) }).map(*.List)], [((10 ..^ 10 + $x) Z (20 ..^ 20 + $y)).map(*.List)] };
law 'zip ends when one source has ended and is used up', @lists, -> @a {
    my ($s, $t) = Supplier.new xx 2;
    my $done = False;
    my @got;
    Supply.zip($s.Supply, $t.Supply).tap: { @got.push: $_ }, done => { $done = True };
    $s.emit($_) for @a;
    $s.done;
    my $early = $done;
    $t.emit($_) for 1 .. @a.elems;
    ('values' => equal(@got.elems, @a.elems), 'not before' => same($early, !@a), 'done' => same($done, True)) };

law 'zip-latest emits the latest of each, once all have emitted', @turns, -> @t {
    alike [played(@t, 2, { Supply.zip-latest($^a, $^b) }).map(&words)], [latest(@t, <- ->).grep(!*.contains('-'))] };
law 'zip-latest of three sources',             @turns3, -> @t {
    alike [played(@t, 3, { Supply.zip-latest($^a, $^b, $^c) }).map(&words)], [latest(@t, <- - ->).grep(!*.contains('-'))] };
law 'zip-latest(:with) is zip-latest and then the operator', @turns, -> @t {
    alike played(@t, 2, { Supply.zip-latest($^a, $^b, :with(&[+])) }),
          [played(@t, 2, { Supply.zip-latest($^a, $^b) }).map(*.sum)] };
law 'zip-latest(:initial) emits from the first value on', @turns, -> @t {
    alike [played(@t, 2, { Supply.zip-latest($^a, $^b, :initial<x y>) }).map(&words)], [latest(@t, <x y>)] };

law 'zip and zip-latest of one supply are that supply', pairs-of(<zip zip-latest>, @lists, :n(40)), -> $m, @a {
    alike emitted(Supply."$m"(Supply.from-list(@a))), [|@a] };
law 'only supplies can be combined',           <merge zip zip-latest>, -> $m {
    my $e = exception-of { Supply."$m"(42) };
    ('type' => $e ~~ X::Supply::Combinator, 'combinator' => same-str($e.?combinator // '', $m)) };

done-laws;
