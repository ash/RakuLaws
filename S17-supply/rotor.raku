# Laws behind roast/S17-supply/batch.t and rotor.t
# Not covered: batch(:seconds), which depends on the clock; snip.t, which is 6.e.
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my &as-list = *.List;

# What rotor may be told: a size, a size with a gap or an overlap, or several of them in turn.
my @shapes = \(1), \(2), \(3), \(5), \(2 => 1), \(3 => -2), \(2 => -1), \(1 => 2), \(3 => 0), \(2, 3), \(2 => 1, 3 => -1), \(1, 2 => -1, 3 => 1);

law 'batch(:elems) is the list batch',         pairs-of(@lists, 1 .. 5), -> @a, $n { gives @a, *.batch(:elems($n)), @a.batch($n), :as(&as-list) };
law 'the batches put together are the values', pairs-of(@lists, 1 .. 5), -> @a, $n { gives @a, *.batch(:elems($n)).map(*.Slip), @a };
law 'every batch but the last is full',        pairs-of(@lists, 1 .. 5), -> @a, $n {
    my @sizes = emitted(Supply.from-list(@a).batch(:elems($n))).map(*.elems);
    alike @sizes, [|($n xx @a div $n), |(@a % $n || Empty)] };
law 'rotor is the list rotor',                 pairs-of(@lists, @shapes), -> @a, $how { gives @a, *.rotor(|$how), @a.rotor(|$how), :as(&as-list) };
law 'rotor(:partial) is the list rotor(:partial)', (([1], \(3 => -2)), |pairs-of(@lists, @shapes)), -> @a, $how {
    gives @a, *.rotor(|$how, :partial), @a.rotor(|$how, :partial), :as(&as-list) };
law 'rotor(:!partial) is rotor',               pairs-of(@lists, @shapes), -> @a, $how { gives @a, *.rotor(|$how, :!partial), @a.rotor(|$how), :as(&as-list) };
law 'rotor(n, :partial) is batch(n)',          pairs-of(@lists, 1 .. 5), -> @a, $n {
    my $s = Supply.from-list(@a);
    alike [emitted($s.rotor($n, :partial)).map(&as-list)], [emitted($s.batch(:elems($n))).map(&as-list)] };

done-laws;
