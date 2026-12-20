# Laws behind roast/S06-routine-modifiers/proxy.t (and the proxies of lvalue-subroutines.t)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints = flat small-ints(:max(9)), ints(:n(40));
my @two  = pairs-of(@ints, @ints, :n(100));

law 'reading a Proxy is FETCH, assigning is STORE', @two, -> $a, $b {
    my $v = $a;
    my sub plus-hundred is rw { Proxy.new(FETCH => method () { 100 + $v }, STORE => method ($new) { $v = $new - 100 }) }
    my $before = plus-hundred() + 0;
    my $assigned = (plus-hundred() = $b) + 0;
    ('fetch' => equal($before, $a + 100), 'store' => equal($v, $b - 100), 'value of the assignment' => equal($assigned, $b), 'fetch again' => equal(plus-hundred() + 0, $b)) };
law 'the value of an assignment is what FETCH gives then, not what was stored', @two, -> $a, $b {
    my $v = $a;
    my sub p is rw { Proxy.new(FETCH => -> $ { $v * 2 }, STORE => -> $, $new { $v = $new + 1 }) }
    equal((p() = $b) + 0, 2 * ($b + 1)) };
law 'a bound Proxy is a variable: op=, ++ and is rw go through it', @two, -> $a, $b {
    my $v = $a;
    my @log;
    my $p := Proxy.new(FETCH => -> $ { $v }, STORE => -> $, $new { @log.push($new); $v = $new });
    $p += $b;
    $p++;
    (-> $x is rw { $x = $x * 2 })($p);
    equal($v, ($a + $b + 1) * 2) && alike(@log, [$a + $b, $a + $b + 1, ($a + $b + 1) * 2]) };
law 'a copy of a Proxy is its value', @ints, -> $a {
    my $v = $a;
    my $p := Proxy.new(FETCH => -> $ { $v }, STORE => -> $, $new { $v = $new });
    my $copy = $p;
    my @in = $p, $p;
    $v = 'later';
    $copy = $copy;
    $copy === $a && @in[0] === $a && same-str($p, 'later') };
law 'a STORE that dies leaves everything as it was', @two, -> $a, $b {
    my $v = $a;
    my $p := Proxy.new(FETCH => -> $ { $v }, STORE => -> $, $new { die 'not positive' unless $new > 0; $v = $new });
    my $e = exception-of({ $p = $b });
    $b > 0 ?? !$e.defined && $v === $b !! $e.defined && same-str($e.message, 'not positive') && $v === $a };
law 'a sub that is not rw gives the value of its Proxy', @two, -> $a, $b {
    my $stored = 0;
    my sub f { Proxy.new(FETCH => -> $ { $a }, STORE => -> $, $new { $stored++ }) }
    equal(f() + 0, $a) && throws-a({ f() = $b }) && equal($stored, 0) };
law 'one Proxy each call, each with its own closure', int-lists(:n(40)), -> @l {
    my @store = 0 xx @l;
    my sub at($i) is rw { Proxy.new(FETCH => -> $ { @store[$i] }, STORE => -> $, $new { @store[$i] = -$new }) }
    at($_) = @l[$_] for ^@l;
    alike(@store, [@l.map(-*)]) };
law 'a Proxy as the value of a method is an attribute with a check', @two, -> $a, $b {
    my class Clamped { has $!v = 0; method v is rw { Proxy.new(FETCH => -> $ { $!v }, STORE => -> $, $new { $!v = ($new min 100) max 0 }) } }
    my $o = Clamped.new;
    $o.v = $a;
    equal($o.v + 0, ($a min 100) max 0) && equal(($o.v = $b) + 0, ($b min 100) max 0) };
law 'a subclass of Proxy may remember: the values assigned over, in order', int-lists(:n(60)), -> @l {
    my class History is Proxy { has @.history }
    my sub historize($value is copy) is raw {
        my $proxy := History.new(FETCH => -> $ { $value }, STORE => -> $, \new { $proxy.VAR.history.push($value); $value = new })
    }
    my $h := historize('first');
    $h = $_ for @l;
    my @all = 'first', |@l;
    ('value' => $h === @all.tail, 'history' => alike([|$h.VAR.history], @all.head(+@l).Array)) };

law 'a sub that gives a Proxy runs once for each read and once for each assignment', (42, |small-ints(:max(9))), -> $x {
    my $kept = $x; my $ran = 0; my $stored = 0;
    my sub rw is rw { $ran++; return-rw Proxy.new: FETCH => method () { 100 + $kept }, STORE => method ($new) { $kept = $new - 100 } }
    my sub other is rw { $ran++; return-rw Proxy.new: FETCH => method () { 10 + $kept }, STORE => method ($new) { $kept = $new - 100 } }
    my sub plain { $ran++; return Proxy.new: FETCH => method () { 10 + $kept }, STORE => method ($new) { $stored++ } }
    my @seen;
    my $a = rw(); @seen.push: $a, $ran; my $b = (rw() = 123); @seen.push: $b, $ran, $kept; my $c = rw(); @seen.push: $c, $ran;
    my $d = other(); @seen.push: $d, $ran; my $e = (other() = 106); @seen.push: $e, $ran, $kept;
    my $f = plain(); @seen.push: $f, $ran; my $died = throws-a({ plain() = 42 }); @seen.push: $ran, $stored;
    ('read and written' => alike(@seen, [$x + 100, 1, 123, 2, 23, 123, 3, 33, 4, 16, 5, 6, 16, 6, 7, 0]), 'not rw' => $died) };

law 'a Proxy shows itself by .VAR.raku, whatever it fetches', (Int, Nil, IterationEnd, 42).map({ [$_] }).List, -> @what {
    my Mu $value := @what[0];
    same-str((Proxy.new: :STORE{ $^a, $^b }, :FETCH{ $value }).VAR.raku.^name, 'Str') };
law 'the same four, written in place', <Int Nil IterationEnd 42>, -> $text {
    use MONKEY-SEE-NO-EVAL;
    (EVAL "(Proxy.new: :STORE\{\$^a,\$^b\}, :FETCH\{$text\}).VAR.raku") ~~ Str:D };
law 'the history of a Proxy of one\'s own after =, ++ and a reset', small-ints(:max(9)), -> $x {
    my class History is Proxy { has @.history }
    my sub historize($value is copy) is raw {
        my $proxy := History.new(FETCH => -> $ { $value }, STORE => -> $, \new { $proxy.VAR.history.push($value); $value = new })
    }
    my $a := historize(42);
    my @fresh = $a.VAR.history;
    my @seen = $a + 0;
    $a = $x; @seen.push: $a + 0;
    my @first = $a.VAR.history;
    $a++; @seen.push: $a + 0;
    my @second = $a.VAR.history;
    $a.VAR.history = ();
    ('values' => alike(@seen, [42, $x, $x + 1]), 'histories' => alike(@fresh, []) && alike(@first, [42]) && alike(@second, [42, $x]), 'reset' => alike($a.VAR.history, [])) };
law 'a Proxy from a sub, bound to a name', @two, -> $a, $b {
    my $kept = $a; my $ran = 0;
    my sub octopus is rw { $ran++; Proxy.new: FETCH => method () { $kept }, STORE => method ($new) { $kept = $new } }
    my $c := octopus();
    my $was = $c + 0;
    $c = $b;
    equal($was, $a) && equal($kept, $b) && equal($c + 0, $b) && equal($ran, 1) };

law 'a STORE that refuses, reached through an is rw sub with an argument', @two, -> $a, $b {
    my $last = $a;
    my sub checked($who) is rw { Proxy.new: FETCH => method () { $last }, STORE => method ($new) { die 'wrong one' unless $who eq 'fish'; $last = $new } }
    my $e = exception-of({ checked('octopus') = $b });
    my $kept = $last;
    my $got = (checked('fish') = $b) + 0;
    ('refused' => same-str($e.defined ?? $e.message !! 'lives', 'wrong one') && $kept === $a, 'taken' => equal($got, $b) && equal(checked('fish') + 0, $b),
     'through another is rw sub' => do {
        my $var = $a;
        my sub lastvar is rw { $var }
        my sub guarded($who) is rw { Proxy.new(FETCH => sub ($self) { lastvar() }, STORE => sub ($self, $new) { die 'wrong one' unless $who eq 'fish'; lastvar() = $new }) }
        my $first = guarded('fish') + 0; my $set = (guarded('fish') = $b) + 0; my $after = guarded('fish') + 0;
        alike([$first, $set, $after, $var], [$a, $b, $b, $b]) && throws-a({ guarded('octopus') = $a }) && equal($var, $b) }) };

law 'a Proxy that puts its argument before what it gives: the assignment gives that too, the variable has what was assigned', (('PRE', 'BAR'), |pairs-of(words-domain(:n(20)), words-domain(:n(20)), :n(60))).List, -> $pre, $word {
    my $real = 'foo';
    my sub shown($prefix) is rw { Proxy.new(FETCH => method () { $prefix ~ lc($real) }, STORE => method ($new) { lc($real = $new) }) }
    my $before = ~shown($pre);
    my $answer = ~(shown($pre) = $word);
    ('before' => same-str($before, $pre ~ 'foo'), 'assignment' => same-str($answer, $pre ~ $word.lc), 'variable' => same-str($real, $word)) };

done-laws;
