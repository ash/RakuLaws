# Laws behind roast/S07-iterationbuffer/iterationbuffer.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @lists = int-lists(:n(80));
my @two   = pairs-of(@lists, @lists, :n(120));

sub buffer($l) { IterationBuffer.new($l.List) }

law 'a buffer made from a list holds the list', @lists, -> $l { my $b = buffer($l);
    ('elems' => equal($b.elems, $l.elems), 'List' => alike($b.List, $l.List), 'Seq' => alike($b.Seq, $l.Seq), 'Slip' => $b.Slip ~~ Slip && alike($b.Slip.List, $l.List), 'type' => $b ~~ IterationBuffer) };
law 'AT-POS gives each element, and Mu past the end', @lists, -> $l { my $b = buffer($l);
    ('elements' => alike((^$l.elems).map({ $b.AT-POS($_) }).List, $l.List), 'past the end' => $b.AT-POS($l.elems) =:= Mu) };
law 'push adds at the end and returns the value', @lists, -> $l { my $b := IterationBuffer.new; my @returned = $l.map({ $b.push($_) });
    ('returned' => alike(@returned.List, $l.List), 'buffer' => alike($b.List, $l.List)) };
law 'unshift adds at the front and returns the value', @lists, -> $l { my $b := IterationBuffer.new; my @returned = $l.map({ $b.unshift($_) });
    ('returned' => alike(@returned.List, $l.List), 'buffer' => alike($b.List, $l.reverse.List)) };
law 'append puts one buffer after another, and leaves the other alone', @two, -> $x, $y { my $a = buffer($x); my $b = buffer($y); my $r := $a.append($b);
    ('joined' => alike($a.List, (|$x, |$y)), 'returns itself' => $r =:= $a || $r === $a, 'other' => alike($b.List, $y.List)) };
law 'prepend puts one buffer before another, and leaves the other alone', @two, -> $x, $y { my $a = buffer($x); my $b = buffer($y); my $r := $a.prepend($b);
    ('joined' => alike($a.List, (|$y, |$x)), 'returns itself' => $r =:= $a || $r === $a, 'other' => alike($b.List, $y.List)) };
law 'a.prepend(b) is b.append(a)', @two, -> $x, $y { alike(buffer($x).prepend(buffer($y)).List, buffer($y).append(buffer($x)).List) };
law 'append is associative', triples-of(@lists, @lists, @lists, :n(60)), -> $x, $y, $z {
    alike(buffer($x).append(buffer($y)).append(buffer($z)).List, buffer($x).append(buffer($y).append(buffer($z))).List) };
law 'BIND-POS stores at an index, returns the value, and grows the buffer', pairs-of(@lists, (0 .. 12).list, :n(120)), -> $l, $i { my $b = buffer($l); my $r = $b.BIND-POS($i, 99);
    ('returned' => equal($r, 99), 'stored' => equal($b.AT-POS($i), 99), 'elems' => equal($b.elems, $l.elems max $i + 1),
     'others' => so((^$l.elems).grep(* != $i).map({ $b.AT-POS($_) === $l[$_] }).all)) };
law 'clear empties the buffer and returns Nil', @lists, -> $l { my $b = buffer($l); my $r := $b.clear;
    ('Nil' => $r === Nil, 'elems' => equal($b.elems, 0), 'List' => alike($b.List, ()), 'usable again' => do { $b.push(1); $b.elems == 1 }) };
law 'a buffer does not follow the array it was made from', @lists, -> $l { my @a = $l.list; my $b = IterationBuffer.new(@a); @a.push(99); equal($b.elems, $l.elems) };
law 'push-all and push-exactly of an iterator fill a buffer', pairs-of(@lists, (0 .. 10).list, :n(100)), -> $l, $n {
    my $all := IterationBuffer.new; my $end := $l.iterator.push-all($all); my $some := IterationBuffer.new; my $r := $l.iterator.push-exactly($some, $n);
    ('push-all' => alike($all.List, $l.List), 'ended' => $end =:= IterationEnd, 'push-exactly' => alike($some.List, $l.head($n).List),
     'result' => ($n <= $l.elems ?? ($r =:= IterationEnd || equal($r, $n)) !! $r =:= IterationEnd)) };

law 'clearing a buffer leaves the one that was appended or prepended to it', @two, -> $x, $y { my $a = buffer($x); my $b = buffer($y); $a.append($b); $a.clear; my $c = buffer($x); my $d = buffer($y); $c.prepend($d); $c.clear;
    ('cleared' => equal($a.elems, 0) && equal($c.elems, 0), 'appended' => alike($b.List, $y.List), 'prepended' => alike($d.List, $y.List)) };

law 'one buffer through push, unshift, BIND-POS, append, prepend and clear: what each returns, and the buffer after each', [1], -> $ {
    my $ib := IterationBuffer.new; my $ib2 := IterationBuffer.new(<a b c>); my @all = 'a', 'b', 'c', 666, 42, 137, 'a', 'b', 'c';
    sub is-now(*@want) { equal($ib.elems, @want.elems) && alike($ib.List, @want.List) && alike((^@want).map({ $ib.AT-POS($_) }).List, @want.List) && alike($ib2.List, <a b c>) && equal($ib2.elems, 3) }
    ('new' => $ib ~~ IterationBuffer && equal($ib.elems, 0) && $ib.AT-POS(0) =:= Mu,
     'push' => same($ib.push(42), 42) && is-now(42), 'unshift' => same($ib.unshift(666), 666) && is-now(666, 42), 'BIND-POS' => same($ib.BIND-POS(2, 137), 137) && is-now(666, 42, 137),
     'List, Slip, Seq' => $ib.List.WHAT === List && $ib.Slip.WHAT === Slip && $ib.Seq.WHAT === Seq && alike($ib.Slip.List, (666, 42, 137)) && alike($ib.Seq.List, (666, 42, 137)),
     'append' => $ib.append($ib2) =:= $ib && is-now(|@all[3 .. *]), 'prepend' => $ib.prepend($ib2) =:= $ib && is-now(|@all), 'clear' => $ib.clear === Nil && is-now()) };

done-laws;
