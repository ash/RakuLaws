# Laws behind roast/S17-promise/then.t
use lib $*PROGRAM.parent(2).add("lib").Str, $*PROGRAM.parent(2).add("S17-supply").Str;
use Test::Laws;
use Supplies;

my @numbers = (-20 .. 20).list;

# A law about then must hold whether it is asked before or after the promise ends.
sub both-ways(&chain, &end) {
    my ($early, $late) = Promise.new xx 2;
    my $a = chain($early);
    end($early);
    end($late);
    my $b = chain($late);
    ($a, $b)
}
sub outcome($p) {
    await Promise.anyof($p, Promise.in(5)) unless $p;
    $p.status ~~ Kept ?? "kept $p.result()" !! $p.status ~~ Broken ?? "broken {$p.cause.message}" !! 'planned' 
}
sub comes-to(&chain, &end, $want) {
    my @p = both-ways(&chain, &end);
    ('asked before' => same-str(outcome(@p[0]), $want), 'asked after' => same-str(outcome(@p[1]), $want)) }

law 'then(f) is kept with what f returns',     @numbers, -> $x { comes-to *.then({ .result * 2 }), *.keep($x), "kept {$x * 2}" };
law 'then gets the promise itself, kept or broken', <keep break>, -> $how {
    comes-to -> $p { $p.then({ $_ === $p ?? .status !! 'another' }) }, { $_."$how"('x') }, $how eq 'keep' ?? 'kept Kept' !! 'kept Broken' };
law 'then(f) is broken when f dies',           @numbers, -> $x { comes-to *.then({ die "no {.result}" }), *.keep($x), "broken no $x" };
law 'f does not run before the promise ends',  (1 .. 20), -> $n {
    my $p = Promise.new;
    my atomicint $count = 0;
    my @all = (^$n).map({ $p.then({ $count⚛++ }) }).eager;
    my $before = ⚛$count;
    $p.keep;
    my $status = outcome(Promise.allof(@all));
    ('before' => equal($before, 0), 'after' => equal(⚛$count, $n), 'in time' => same-str($status, 'kept True')) };
law 'a chain of thens is the composition',     pairs-of(@numbers, 0 .. 10, :n(100)), -> $x, $k {
    comes-to -> $p { my $q = $p; $q = $q.then({ .result + 1 }) for ^$k; $q }, *.keep($x), "kept {$x + $k}" };
law 'then can mend a broken promise',          words-domain(:n(30)), -> $w { comes-to *.then({ 'mended ' ~ .cause.message }), *.break($w), "kept mended $w" };

# andthen runs for a kept promise only, orelse for a broken one only; otherwise the ending goes through.
law 'andthen runs when kept',                  @numbers, -> $x { comes-to *.andthen({ .result * 2 }), *.keep($x), "kept {$x * 2}" };
law 'andthen lets a break through',            words-domain(:n(30)), -> $w { comes-to *.andthen({ 'never' }), *.break($w), "broken $w" };
law 'orelse runs when broken',                 words-domain(:n(30)), -> $w { comes-to *.orelse({ .cause.message ~ '!' }), *.break($w), "kept $w!" };
law 'orelse lets a keep through',              @numbers, -> $x { comes-to *.orelse({ 'never' }), *.keep($x), "kept $x" };
law 'a chain of andthen and orelse goes as if step by step', pairs-of(lists-of(('andthen ok', 'andthen dies', 'orelse ok', 'orelse dies', 'then ok'), :max(6)), <keep break>, :n(150)), -> @steps, $end {
    my $want = $end eq 'keep' ?? 'kept s' !! 'broken s';
    for @steps.kv -> $i, $step {
        my ($how, $what) = $step.words;
        next if $how eq 'andthen' && $want.starts-with('broken') || $how eq 'orelse' && $want.starts-with('kept');
        $want = $what eq 'ok' ?? "kept $i" !! "broken $i";
    }
    my &chain = -> $p {
        my $q = $p;
        for @steps.kv -> $i, $step {
            my ($how, $what) = $step.words;
            $q = $q."$how"({ $what eq 'ok' ?? $i !! die($i) });
        }
        $q }
    comes-to &chain, *."$end"('s'), $want };
law 'the dynamic variables are those of the place of the then', @numbers.head(20), -> $x {
    my $*HERE = $x;
    my $p = Promise.new;
    my $q = $p.then({ $*HERE });
    $p.keep;
    same-str outcome($q), "kept $x" };

done-laws;
