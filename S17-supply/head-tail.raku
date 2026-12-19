# Laws behind roast/S17-supply/head.t, tail.t and skip.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my @cut = pairs-of(@lists, -2 .. 10);

law 'head(n) is the list head',                @cut, -> @a, $n { gives @a, *.head($n), @a.head($n) };
law 'tail(n) is the list tail',                @cut, -> @a, $n { gives @a, *.tail($n), @a.tail($n) };
law 'skip(n) is the list skip',                @cut, -> @a, $n { gives @a, *.skip($n), @a.skip($n) };
law 'head is head(1)',                         @lists, -> @a { gives @a, *.head, @a.head(1) };
law 'tail is tail(1)',                         @lists, -> @a { gives @a, *.tail, @a.tail(1) };
law 'skip is skip(1)',                         @lists, -> @a { gives @a, *.skip, @a.skip(1) };
law 'head and tail of * and Inf are everything', @lists, -> @a {
    |gives(@a, *.head(*), @a), |gives(@a, *.head(Inf), @a), |gives(@a, *.tail(*), @a), |gives(@a, *.tail(Inf), @a) };
law 'head(*-n) leaves out the last n',         pairs-of(@lists, 0 .. 10), -> @a, $n { gives @a, *.head(*-$n), @a.head(*-$n) };
law 'tail(*-n) leaves out the first n',        pairs-of(@lists, 0 .. 10), -> @a, $n { gives @a, *.tail(*-$n), @a.skip($n) };

# Consequences.
law 'head(n) then skip(n) are the whole',      pairs-of(@lists, 0 .. 10), -> @a, $n {
    my $s = Supply.from-list(@a);
    alike [|emitted($s.head($n)), |emitted($s.skip($n))], [|@a] };
law 'skip(m).head(n) is a slice',              triples-of(@lists, 0 .. 5, 0 .. 5), -> @a, $m, $n { gives @a, *.skip($m).head($n), @a[$m ..^ $m + $n].grep(*.defined) };
law 'head(n) is done as soon as it has n values', pairs-of(@lists, 1 .. 6), -> @a, $n {
    my $source = Supplier.new;
    my ($got, $done) = 0, False;
    $source.Supply.head($n).tap: { $got++ }, done => { $done = True };
    $source.emit($_) for @a;
    ('done' => same($done, @a >= $n), 'emitted' => equal($got, @a.elems min $n)) };
law 'head(n) stops a supply block that has more to emit', 0 .. 20, -> $n {
    my $i = 0;
    my @got = emitted(supply { while $i < 500 { emit $i++ } }.head($n));
    ('emitted' => alike(@got, [^$n]), 'stopped' => $i < 500) };
law 'a count that is not a number is refused', <head tail skip>, -> $m { throws-a { emitted Supply.from-list(1 .. 3)."$m"('foo') } };

done-laws;
