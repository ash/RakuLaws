# Laws behind roast/S07-hyperrace/basics.t and stress.t
# Not covered: concurrent calls of .iterator from many threads (a property of schedules, not of values); the timing parts of stress.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# A list, a batch size and a degree. Order must not depend on the last two.
my @lists   = int-lists(:n(40), :max(30));
my @batches = 1, 2, 3, 5, 64;
my @degrees = 1, 2, 4;
my @lbd     = triples-of(@lists, @batches, @degrees, :n(90));
my @few     = triples-of(@lists, @batches, @degrees, :n(40));
my @long    = triples-of((100, 257, 1000), @batches, @degrees, :n(12));

# What a race gives may come in any order, so it is compared sorted.
sub in-order($a, $b)  { alike($a.List, $b.List) }
sub any-order($a, $b) { alike($a.sort.List, $b.sort.List) }

law 'hyper map is map', @lbd, -> $l, $batch, $degree { in-order($l.hyper(:$batch, :$degree).map(* * 3 + 1), $l.map(* * 3 + 1)) };
law 'race map is map in some order', @lbd, -> $l, $batch, $degree { any-order($l.race(:$batch, :$degree).map(* * 3 + 1), $l.map(* * 3 + 1)) };
law 'hyper grep is grep', @lbd, -> $l, $batch, $degree { in-order($l.hyper(:$batch, :$degree).grep(* %% 2), $l.grep(* %% 2)) };
law 'race grep is grep in some order', @lbd, -> $l, $batch, $degree { any-order($l.race(:$batch, :$degree).grep(* %% 2), $l.grep(* %% 2)) };
law 'stages chain: map, grep and map again', @lbd, -> $l, $batch, $degree {
    my $want = $l.map(* + 1).grep(* > 0).map(* ** 2).List;
    ('hyper' => in-order($l.hyper(:$batch, :$degree).map(* + 1).grep(* > 0).map(* ** 2), $want),
     'race'  => any-order($l.race(:$batch, :$degree).map(* + 1).grep(* > 0).map(* ** 2), $want)) };
law 'grep with a type', @few, -> $l, $batch, $degree { my @mixed = $l.map({ $_ %% 2 ?? $_ !! ~$_ }); in-order(@mixed.hyper(:$batch, :$degree).grep(Int), @mixed.grep(Int)) };
law 'grep with a value', @few, -> $l, $batch, $degree { in-order($l.hyper(:$batch, :$degree).grep(2), $l.grep(2)) };
law 'grep with a junction', @few, -> $l, $batch, $degree { in-order($l.hyper(:$batch, :$degree).grep(1 | 3), $l.grep(1 | 3)) };
law 'grep with a regex', @few, -> $l, $batch, $degree { in-order($l.hyper(:$batch, :$degree).grep(/1/), $l.grep(/1/)) };
law 'grep with :k, :kv and :p', @few, -> $l, $batch, $degree {
    ('k'  => in-order($l.hyper(:$batch, :$degree).grep(* > 0, :k),  $l.grep(* > 0, :k)),
     'kv' => in-order($l.hyper(:$batch, :$degree).grep(* > 0, :kv), $l.grep(* > 0, :kv)),
     'p'  => in-order($l.hyper(:$batch, :$degree).grep(* > 0, :p),  $l.grep(* > 0, :p))) };
law 'a block that gives a Slip gives all its elements, Empty gives none', @few, -> $l, $batch, $degree {
    my &f = { $_ > 0 ?? ($_ xx ($_ min 3)).Slip !! Empty };
    ('hyper' => in-order($l.hyper(:$batch, :$degree).map(&f), $l.map(&f)), 'race' => any-order($l.race(:$batch, :$degree).map(&f), $l.map(&f))) };
law 'a block that gives a list gives one element', @few, -> $l, $batch, $degree {
    in-order($l.hyper(:$batch, :$degree).map({ ($_, $_ + 1) }), $l.map({ ($_, $_ + 1) })) };
law 'map with a named sub and with a multi', @few, -> $l, $batch, $degree { my sub f($x) { $x * 2 }; my multi g(Int $x) { -$x };
    ('sub' => in-order($l.hyper(:$batch, :$degree).map(&f), $l.map(&f)), 'multi' => in-order($l.hyper(:$batch, :$degree).map(&g), $l.map(&g))) };
law 'hyper and race with nothing to do keep the elements', @few, -> $l, $batch, $degree {
    ('hyper' => in-order($l.hyper(:$batch, :$degree), $l), 'race' => any-order($l.race(:$batch, :$degree), $l),
     'defaults' => in-order($l.hyper, $l), 'race, defaults' => any-order($l.race, $l)) };
law 'long lists, where many batches are in flight', @long, -> $n, $batch, $degree {
    ('hyper' => in-order((^$n).hyper(:$batch, :$degree).map(* + 1).map(* * 2), (^$n).map((* + 1) * 2)),
     'race'  => any-order((^$n).race(:$batch, :$degree).map(* + 1).map(* * 2), (^$n).map((* + 1) * 2))) };
law 'strings go through a hyper whole', lists-of(strings(:n(60)), :n(40)), -> $l {
    ('uc' => in-order($l.hyper(:batch(2)).map(*.uc), $l.map(*.uc)), 's///' => in-order($l.hyper(:batch(2)).map({ S:g/a/b/ }), $l.map({ S:g/a/b/ }))) };

# What a hyper is.
law 'the types, through every stage', @few, -> $l, $batch, $degree { my $h = $l.hyper(:$batch, :$degree); my $r = $l.race(:$batch, :$degree);
    ('hyper' => $h.WHAT === HyperSeq, 'race' => $r.WHAT === RaceSeq, 'hyper.map' => $h.map(* + 1).WHAT === HyperSeq, 'race.grep' => $r.grep(* > 1).WHAT === RaceSeq) };
law 'hyper and race change into each other and into a Seq', @few, -> $l, $batch, $degree { my $want = $l.map((* + 1) * 2).List;
    ('race.hyper'  => any-order($l.race(:$batch, :$degree).map(* + 1).hyper.map(* * 2), $want),
     'hyper.race'  => any-order($l.hyper(:$batch, :$degree).map(* + 1).race.map(* * 2), $want),
     'hyper.Seq'   => in-order($l.hyper(:$batch, :$degree).map(* + 1).Seq.map(* * 2), $want),
     'race.Seq'    => any-order($l.race(:$batch, :$degree).map(* + 1).Seq.map(* * 2), $want),
     'types'       => $l.race.hyper.WHAT === HyperSeq && $l.hyper.race.WHAT === RaceSeq && $l.hyper.Seq.WHAT === Seq && $l.race.Seq.WHAT === Seq) };
law 'elems, sum, reduce and Numeric', @few, -> $l, $batch, $degree {
    ('elems'    => equal($l.hyper(:$batch, :$degree).elems, $l.elems), 'race elems' => equal($l.race(:$batch, :$degree).elems, $l.elems),
     'Numeric'  => equal(+$l.hyper(:$batch, :$degree), $l.elems),
     '[+]'      => equal(([+] $l.hyper(:$batch, :$degree)), $l.sum), 'race [+]' => equal(([+] $l.race(:$batch, :$degree).map(* + 1)), $l.sum + $l.elems),
     'sum'      => equal($l.hyper(:$batch, :$degree).map(* * 2).sum, 2 * $l.sum)) };
law 'is-lazy is False', @few, -> $l, $batch, $degree { $l.hyper(:$batch, :$degree).is-lazy === False && $l.race(:$batch, :$degree).map(* + 1).is-lazy === False };
law 'assigning a hyper to an array, a list or a hash', @few, -> $l, $batch, $degree { my @a = $l.hyper(:$batch, :$degree).map(* + 1); my %h = $l.hyper(:$batch, :$degree).map({ $_ => $_ ** 2 });
    ('Array' => alike(@a.List, $l.map(* + 1).List), 'Hash' => alike(%h.Map, $l.map({ $_ => $_ ** 2 }).Map)) };
law 'the block runs once for each element, also in sink context', @few, -> $l, $batch, $degree { my atomicint $n = 0; my atomicint $m = 0;
    $l.hyper(:$batch, :$degree).map({ $n⚛++ }); $l.race(:$batch, :$degree).map({ $m⚛++ });
    ('hyper' => equal($n, $l.elems), 'race' => equal($m, $l.elems)) };
law 'a hyper can be iterated once', @few, -> $l, $batch, $degree { my $h = $l.hyper(:$batch, :$degree); my $r = $l.race(:$batch, :$degree); $h.iterator; $r.iterator;
    ('hyper' => throws-a({ $h.iterator }, X::Seq::Consumed), 'race' => throws-a({ $r.iterator }, X::Seq::Consumed)) };
law 'a hyper inside a hyper', int-lists(:n(15), :max(6)), -> $l {
    in-order($l.hyper(:batch(1)).map(-> $x { $l.hyper(:batch(2)).map(* + $x).sum }), $l.map(-> $x { $l.map(* + $x).sum })) };

# What goes wrong.
law 'an exception in the block comes out, whatever element threw it', triples-of((1, 2, 10, 200), @batches, (0, 1, 7, 150), :n(30)), -> $n, $batch, $at { my $bad = $at mod $n;
    my sub boom($x) { $x == $bad ?? die("boom $x") !! $x };
    ('hyper map'  => same-str((exception-of { (^$n).hyper(:$batch).map(&boom).eager }).message, "boom $bad"),
     'race map'   => same-str((exception-of { (^$n).race(:$batch).map(&boom).eager }).message, "boom $bad"),
     'hyper grep' => same-str((exception-of { (^$n).hyper(:$batch).grep({ boom($_); True }).eager }).message, "boom $bad"),
     'sink'       => throws-a({ sink (^$n).hyper(:$batch).map(&boom); 1 })) };
law 'a batch or a degree below 1 is refused, and the exception says which',
    (<hyper race> X <batch degree> X (0, -1, -5)).map(*.List).List, -> $method, $name, $value {
    my $e = exception-of { (^10)."$method"(|($name => $value)) };
    ('type' => $e ~~ X::Invalid::Value) , |($e ~~ X::Invalid::Value ?? ('method' => same-str($e.method, $method), 'name' => same-str($e.name, $name), 'value' => equal($e.value, $value)) !! ()) };

# Exceptions that cross more than one hyper, and what threads might disturb.
law 'an exception in a plain for over a hyper or a race is not lost', (<hyper race> X (1, 2, 64, 65, 1000)).List, -> ($m, $n) { my $runs = 0; my $e = exception-of { for (1 .. $n)."$m"() { $runs++; die "at once" }; 1 }; ('message' => $e ~~ X::AdHoc && same-str($e.message, 'at once'), 'ran once' => equal($runs, 1)) };
law 'nor one in a hyper inside a hyper, of either kind', (<hyper race> X <hyper race> X (1, 5)).List, -> ($outer, $inner, $n) { throws-a({ my @r = (^$n)."$outer"(:batch(1), :degree(1)).map({ my @s = (^$n)."$inner"(:batch(1), :degree(1)).map({ die 'deep' }) }); 1 }) };
my $bytes = Blob.new((^1000).map({ rnd(128) }));
law 'a slice of a Blob goes through map as it does without them', triples-of((0, 8, 500), (8, 600, 906), @batches, :n(12)), -> $from, $to, $batch { my &f = { .fmt('%20x') }; my $want = $bytes[$from .. $to].map(&f).List; ('hyper' => alike($bytes[$from .. $to].hyper(:$batch).map(&f).List, $want), 'race' => alike($bytes[$from .. $to].race(:$batch).map(&f).sort.List, $want.sort.List)) };
law 'sprintf in many threads gives each its own result', (('%s %s', -> $i { "$i 42" }), ('%1$s %2$s', -> $i { "$i 42" }), ('%2$s %1$s', -> $i { "42 $i" }), ('%05d|%-4d', -> $i { '0' x (5 - $i.chars) ~ "$i|42  " })), -> $format, &want { (^200).race(:batch(1)).map({ sprintf $format, $_, 42 }).sort.List eqv (^200).map(&want).sort.List };
law 'of many threads that ask for the iterator one gets it, the others X::Seq::Consumed', (<hyper race> X ^6).List, -> ($m, $) { my $seq = (^10)."$m"(); my $start = Promise.new; my @all = (^4).map({ start { await Promise.anyof($start, Promise.in(20)); my $e = exception-of({ $seq.iterator; 1 }); $e.defined ?? $e.^name !! 'one' } }); $start.keep; await Promise.anyof(Promise.allof(@all), Promise.in(30));
    ('all ended' => equal(@all.grep(*.status == Kept).elems, 4), 'results' => alike(@all.grep(*.status == Kept).map(*.result).sort.List, ('X::Seq::Consumed' xx 3, 'one').flat.List)) };

done-laws;
