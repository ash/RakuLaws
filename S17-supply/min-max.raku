# Laws behind roast/S17-supply/min.t, max.t, minmax.t, produce.t and reduce.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent.Str;
use Test::Laws;
use Supplies;

my @lists = int-lists;
my @some = @lists.grep(*.elems).list;
my @texts = lists-of(<a A b B c C d D>);

# The values that beat everything before them.
sub records(@a, &beats) {
    my $best;
    @a.grep({ !$best.defined || beats($_, $best) ?? do { $best = $_; True } !! False }).eager
}

law 'max emits each new greatest value',       @lists, -> @a { gives @a, *.max, records(@a, * > *) };
law 'min emits each new least value',          @lists, -> @a { gives @a, *.min, records(@a, * < *) };
law 'max(key) emits each new greatest by key', @texts, -> @a { gives @a, *.max(*.lc), records(@a, { $^a.lc gt $^b.lc }) };
law 'min(key) emits each new least by key',    @texts, -> @a { gives @a, *.min(*.lc), records(@a, { $^a.lc lt $^b.lc }) };
law 'max(comparison) goes by the comparison',  @lists, -> @a { gives @a, *.max({ $^b <=> $^a }), records(@a, * < *) };
law 'the last max and min are those of the list', @some, -> @a {
    my $s = Supply.from-list(@a);
    ('max' => equal(emitted($s.max).tail, @a.max), 'min' => equal(emitted($s.min).tail, @a.min)) };
law 'minmax emits the range so far whenever it grows', @lists, -> @a {
    gives @a, *.minmax, (1 .. @a.elems).map({ @a.head($_).min .. @a.head($_).max }).squish(:with(&[eqv])) };
law 'the last minmax is that of the list',     @some, -> @a { alike emitted(Supply.from-list(@a).minmax).tail, @a.minmax };
law 'min, max and minmax want code',           <min max minmax>, -> $m { throws-a { emitted Supply.from-list(1 .. 3)."$m"(23) } };

law 'produce is the list produce',             @lists, -> @a { gives @a, *.produce(&[+]), @a.produce(&[+]) };
law 'produce combines from the left',          @lists, -> @a { gives @a, *.produce(&[-]), @a.produce(&[-]) };
law 'produce(~) emits every beginning',        @texts, -> @a { gives @a, *.produce(&[~]), (1 .. @a.elems).map({ @a.head($_).join }) };
law 'produce(max).squish is max',              @lists, -> @a {
    my $s = Supply.from-list(@a);
    alike emitted($s.produce(&[max]).squish), emitted($s.max) };
law 'reduce is the list reduce',               @some, -> @a { gives @a, *.reduce(&[+]), (@a.reduce(&[+]),) };
law 'reduce combines from the left',           @some, -> @a { gives @a, *.reduce(&[-]), (@a.reduce(&[-]),) };
law 'reduce emits the last value of produce',  @some, -> @a {
    my $s = Supply.from-list(@a);
    alike emitted($s.reduce(&[-])), emitted($s.produce(&[-]).tail) };
law 'produce and reduce want code',            <produce reduce>, -> $m { throws-a { emitted Supply.from-list(1 .. 3)."$m"(23) } };

my %op = '+' => &[+], '*' => &[*], '~' => &[~], 'max' => &[max];
table 'reduce-of-nothing', <+ * ~ max>, -> $op { emitted(Supply.from-list(()).reduce(%op{$op})).raku };

done-laws;
