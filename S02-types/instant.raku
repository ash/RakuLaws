# Laws behind roast/S02-types/instants-and-durations.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @posix = flat 0, 1, -1, 1295002122, 1303059935, 2**32, 400.2, -400.2, (^80).map({ rnd(4000000000) - 1000000000 }), (^40).map({ (rnd(2000000001) - 1000000000) / 1000 });
my @secs  = flat 0, 1, -1, 0.5, 0.125, 86400, (^60).map({ (rnd(2000001) - 1000000) / 100 });
# Times that are not a whole number of nanoseconds.
my @fine  = 1/3, -1/3, 33/7, -33/7, 1/7, 2/3, 1e-10, 1/1024/1024/1024/8;
my @two   = pairs-of(@posix, @posix, :n(300));
my @ps    = pairs-of(@posix, @secs, :n(300));
sub at($p) { Instant.from-posix($p) }

law 'an Instant is made from POSIX time and gives it back', @posix, -> $p { my $i = at($p); $i ~~ Instant:D && equal($i.to-posix[0], $p) && $i.to-posix[1] === False && alike(Instant.from-posix(|$i.to-posix), $i) && $i.Instant === $i };
law 'an Instant and a Duration keep any time to the nanosecond', @fine, -> $p { my sub kept($t, $want) { (($t - $want).abs < 1/1000000000) || Mismatch.new(got => $t, :$want) };
    ('Instant' => kept(at($p).to-posix[0], $p), 'Duration' => kept(Duration.new($p).Rat, $p), 'the difference' => kept(((at($p) + $p) - at($p)).Rat, $p)) };
law 'Instants order as their times do',              @two, -> $a, $b { (at($a) < at($b)) === ($a < $b) && (at($a) == at($b)) === ($a == $b) && (at($a) <=> at($b)) === ($a <=> $b) && (at($a) cmp at($b)) === ($a <=> $b)
    && (at($a) >= at($b)) === ($a >= $b) && (at($a) max at($b)) == at($a max $b) };
law 'Instant - Instant is a Duration, Instant ± a number is an Instant', @two, -> $a, $b { my $d = at($b) - at($a);
    $d ~~ Duration && $d ~~ Real && (at($a) + $d) ~~ Instant && ($d + at($a)) ~~ Instant && (at($a) - $d) ~~ Instant && (at($a) + 5) ~~ Instant && (5 + at($a)) ~~ Instant && (at($a) - 1/3) ~~ Instant };
law 'A + (B - A) is B, and (A + d) - A is d',         @ps, -> $p, $s { my $a = at($p); my $b = at($p + $s); ($a + ($b - $a)) == $b && equal(($a + $s) - $a, $s) && ($a + $s - $s) == $a && ($a + $s) == $b };
law 'the Duration between two Instants is the difference of their times, give or take the leap seconds between them', @two, -> $a, $b { my $d = at($b) - at($a);
    ($d - ($b - $a)).abs <= 40 && ($a == $b || ($d > 0) === ($b > $a)) };
law 'Instant + Instant is refused, and Instant.new',  @two, -> $a, $b { !(try { my $sum = at($a) + at($b); 1 }) && !(try { Instant.new($a); 1 }) };
law 'Instant.raku round trips',                       @posix, -> $p { my $i = at($p); my $j = Instant.from-posix($p, True); alike(EVAL($i.raku), $i) && alike(EVAL($j.raku), $j) && EVAL($i.raku) ~~ Instant };
law 'a Duration is a Real that does arithmetic',      pairs-of(@secs, @secs), -> $s, $t { my ($d, $e) = Duration.new($s), Duration.new($t);
    ('value' => equal($d, $s) && equal($d.tai, $s), 'type' => $d ~~ Duration && $d ~~ Real && $d ~~ Cool, '+' => ($d + $e) ~~ Duration && equal($d + $e, $s + $t), '-' => ($d - $e) ~~ Duration && equal($d - $e, $s - $t),
     'number' => equal($d + $t, $s + $t) && equal($d * 2, $s * 2), 'order' => ($d < $e) === ($s < $t) && ($d <=> $e) === ($s <=> $t), 'mod' => ($t <= 0 || ($d % $e) ~~ Duration), 'neg' => equal(-$d, -$s)) };
law 'now is an Instant that does not go backwards',   (^20).list, -> $ { my $a = now; my $b = now; $a ~~ Instant:D && $b >= $a && ($b - $a) ~~ Duration && ($b - $a) < 5 && (now + 300) ~~ Instant && EVAL('now +300') ~~ Instant && now.Instant ~~ Instant:D
    && Instant.Instant ~~ Instant:U && (time - now.to-posix[0]).abs < 5 };
law 'an Instant gives the DateTime of its POSIX time', @posix.grep({ $_ ~~ Int && 0 <= $_ < 4000000000 }).list, -> $p { equal(DateTime.new(at($p)).posix, $p) && DateTime.new($p).Instant == at($p) && at($p).DateTime ~~ DateTime };

table 'instant-raku', (0, 1, -1, 33/7, 400.2, 2**32, 1295002122), -> $p { at($p).raku ~ ' ' ~ at($p).gist };

done-laws;
