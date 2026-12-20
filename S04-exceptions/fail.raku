# Laws behind roast/S04-exceptions/fail.t and pending.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints     = flat small-ints(:max(9)), ints(:n(30));
my @words    = words-domain(:n(60));
my @payloads = flat @ints.head(25), 'text', 'two words', 2.5, 1e3, True, [1, 2], (3, 4), 'k' => 1;

class X::Law is Exception { has $.n; method message { "law $!n" } }

sub failing($p) { fail $p }

# Ways of asking a Failure whether it is one. Each marks it handled.
my %tests =
    'defined' => -> $f { $f.defined },
    'Bool'    => -> $f { $f.Bool },
    'so'      => -> $f { $f.so },
    'not'     => -> $f { $f.not },
    '?'       => -> $f { ?$f },
    '!'       => -> $f { !$f },
    '//'      => -> $f { $f // 0 },
    'orelse'  => -> $f { $f orelse 0 },
    'if'      => -> $f { if $f { 1 } else { 0 } },
    'with'    => -> $f { with $f { 1 } else { 0 } },
    '||'      => -> $f { $f || 0 };
# Ways of using a Failure as a value. Each throws its exception, if nothing handled it.
my %uses =
    'Str'      => -> $f { ~$f },
    'Numeric'  => -> $f { +$f },
    'add'      => -> $f { $f + 1 },
    'concat'   => -> $f { $f ~ 'x' },
    'method'   => -> $f { $f.chars },
    'index'    => -> $f { $f[0] },
    'self'     => -> $f { $f.self },
    'sink'     => -> $f { sink $f; 1 },
    'Int'      => -> $f { $f.Int },
    'typed'    => -> $f { my Int $x = $f; 1 };

# ---- fail makes a Failure ----

law 'fail returns a Failure from the routine: undefined, false, and not thrown', @payloads, -> $p {
    my $f = failing($p);
    my $is = $f ~~ Failure;
    ('Failure' => $is, 'undefined' => !$f.defined, 'false' => !$f) };
law 'the Failure holds what was failed with', @payloads, -> $p {
    my $f = failing($p);
    $f.so;
    ('exception' => $f.exception ~~ Exception, 'payload' => $f.exception.payload eqv $p) };
law 'fail with a string makes an X::AdHoc with that message', @words, -> $w {
    my $f = failing($w);
    $f.so;
    ('type' => $f.exception ~~ X::AdHoc, 'message' => same-str($f.exception.message, $w)) };
law 'fail with an exception keeps that very exception', @ints, -> $x {
    my $e = X::Law.new(n => $x);
    my $f = failing($e);
    $f.so;
    ('same' => $f.exception === $e, 'type' => $f.exception ~~ X::Law, 'field' => $f.exception.n === $x) };
law 'what stands before fail runs, what stands after does not', @ints, -> $x {
    my @t;
    my sub f { @t.push: 'before'; fail $x if $x > 0; @t.push: 'after'; 1 }
    my $r = f();
    $r.so;
    alike(@t, $x > 0 ?? ['before'] !! ['before', 'after']) };
law 'fail leaves through loops and blocks of the routine', pairs-of((0 .. 8).list, (0 .. 10).list, :n(100)), -> $n, $k {
    my $done = 0;
    my sub f { for ^$n { { fail 'out' if $_ == $k }; $done++ }; 'end' }
    my $r = f();
    ('done' => equal($done, min($n, $k)), 'result' => ($k < $n ?? $r ~~ Failure && !$r.defined !! $r eq 'end')) };
law 'a routine with a return type may still fail', @ints, -> $x {
    my Int sub typed { fail "typed $x" }
    my Int sub returned { return fail "typed $x" }
    my ($a, $b) = typed(), returned();
    ('fail' => $a ~~ Failure && !$a.defined, 'return fail' => $b ~~ Failure && !$b.defined) };
law 'Failure.new without an exception says Failed', [1], -> $x {
    my $f = Failure.new;
    $f.so;
    same-str($f.exception.message, 'Failed') };

# ---- handled or not ----

law 'a new Failure is not handled; asking whether it is one handles it', (%tests.keys.sort X @payloads.head(8)).map(*.List.item).list, -> $t {
    my ($how, $p) = $t.list;
    my $f = failing($p);
    my $before = $f.handled;
    my $lived = (try { %tests{$how}($f); True }) // False;
    ('before' => !$before, 'lives' => $lived, 'after' => $f.handled) };
law 'using an unhandled Failure as a value throws its exception', (%uses.keys.sort X @words.head(8)).map(*.List.item).list, -> $t {
    my ($how, $w) = $t.list;
    my $f = failing($w);
    my $lived = (try { %uses{$how}($f); True }) // False;
    my $e = $!;
    $f.so;                                   # so that it does not warn when it is collected
    ('throws' => !$lived, 'message' => ?($e.defined && $e.message.contains($w))) };
law 'handled is a flag that can be set and cleared', @payloads, -> $p {
    my $f = failing($p);
    my @seen = $f.handled;
    $f.handled = True;
    @seen.push: $f.handled;
    $f.handled = False;
    @seen.push: $f.handled;
    $f.so;
    @seen.push: $f.handled;
    alike(@seen, [False, True, False, True]) };
law 'a handled Failure passes through .self; an unhandled one is thrown by it', @words, -> $w {
    my $f = failing($w);
    my $thrown = !(try { $f.self; True }).defined;
    $f.so;
    my $g = failing($w);
    $g.so;
    ('unhandled' => $thrown, 'handled' => $g.self === $g) };
law 'a Failure with // or || gives the other side', pairs-of(@payloads, @ints), -> $p, $d {
    ('//' => (failing($p) // $d) === $d, '||' => (failing($p) || $d) === $d, 'orelse' => (failing($p) orelse $d) === $d) };
law 'n Failures kept in an array are n Failures, none thrown, each handled on its own', (0 .. 8).list, -> $n {
    my @f = (^$n).map({ failing($_) });
    my $all = @f.grep(Failure).elems;
    .so for @f.head($n div 2);
    my $handled = @f.grep(*.handled).elems;
    .so for @f;
    ('Failures' => equal($all, $n), 'handled' => equal($handled, $n div 2), 'payloads' => alike([@f.map(*.exception.payload)], [^$n])) };
law 'fail with a handled Failure gives an unhandled one with the same exception', @ints, -> $x {
    my sub inner { fail X::Law.new(n => $x) }
    my sub outer { inner() orelse fail $_ }
    my sub method-form { inner() orelse .&fail }
    my ($a, $b) = outer(), method-form();
    my @before = $a.handled, $b.handled;
    $a.so; $b.so;
    ('unhandled' => alike(@before, [False, False]), 'type' => $a.exception ~~ X::Law && $b.exception ~~ X::Law,
     'field' => $a.exception.n === $x) };

# ---- fail outside a routine, and use fatal ----

law 'fail outside a routine is die', @payloads, -> $p {
    use MONKEY-SEE-NO-EVAL;
    my $here = False;
    my $died;
    EVAL 'my $dummy = fail $p; $here = True; CATCH { default { $died = $_ } }';
    ('caught' => $died ~~ Exception, 'payload' => $died.payload eqv $p, 'rest' => !$here) };
law 'under use fatal a call that fails throws', @words.head(6), -> $w {
    my $after = False;
    my $r = try { use fatal; my $x = failing($w); $after = True; 1 };
    ('throws' => !$r.defined, 'rest' => !$after, 'message' => same-str($!.message, $w)) };
law 'under use fatal a Failure that is only tested does not throw', (%tests.keys.sort.grep(* ne 'with' | 'orelse' | 'Bool' | 'so' | 'not') X @words.head(5)).map(*.List.item).list, -> $t {
    my ($how, $w) = $t.list;
    use fatal;
    my $lived = (try {
        given $how {
            when 'defined' { my $x = defined failing($w) }
            when '?'       { my $x = ?failing($w) }
            when '!'       { my $x = !failing($w) }
            when '//'      { my $x = failing($w) // 0 }
            when '||'      { my $x = failing($w) || 0 }
            when 'if'      { my $x = do if failing($w) { 1 } else { 0 } }
        }
        True }) // False;
    $lived };
law 'use fatal belongs to the scope it is written in, not to the routines called from it', @ints, -> $x {
    my sub quiet { failing('no') or $x }
    my sub loud(&todo) { use fatal; todo() }
    loud(&quiet) === $x };

# ---- die ----

law 'die throws: nothing after it runs, and try gives the exception in $!', @payloads, -> $p {
    my $after = False;
    try { die $p; $after = True }
    ('rest' => !$after, 'exception' => $! ~~ Exception, 'payload' => $!.payload eqv $p) };
law 'die with several arguments joins them in the message', pairs-of(@words, @ints), -> $w, $x {
    try { die $w, ' ', $x }
    same-str($!.message, "$w $x") };
law 'die with an exception throws that very exception', @ints, -> $x {
    my $e = X::Law.new(n => $x);
    try { die $e }
    my $a = $!;
    try { $e.throw }
    ('die' => $a === $e, 'throw' => $! === $e, 'message' => same-str($!.message, "law $x")) };
law 'die without arguments says Died, or throws the $! of its routine again', @words, -> $w {
    my sub clean { die }
    my sub again { try { die $w }; die }
    try clean();
    my $first = $!.message;
    try again();
    ('Died' => same-str($first, 'Died'), 'again' => same-str($!.message, $w)) };
law 'an exception passes through d calls to the nearest try', (0 .. 10).list, -> $depth {
    my @t;
    my sub down($d) { @t.push: "in $d"; $d == 0 ?? die("bottom") !! down($d - 1); @t.push: "out $d" }
    try down($depth);
    alike(@t, [(reverse 0 .. $depth).map({ "in $_" })]) && same-str($!.message, 'bottom') };
law '$! is the latest exception of its routine, and each routine has its own', pairs-of(@words, @words), -> $a, $b {
    my sub inner { try { die $b }; $!.message }
    try { die $a }
    my $seen = inner();
    ('inner' => same-str($seen, $b), 'outer' => same-str($!.message, $a)) };

law 'a Failure asked for its truth or whether it is defined answers with a Bool', @payloads, -> $p { my sub f { fail $p }; my $a = f(); my $b = f(); my $c = f(); my $d = f(); my $e = f();
    ('?' => (?$a) === False, '.defined' => $b.defined === False, '!' => (!$c) === True, 'so' => (so $d) === False, '.Bool' => $e.Bool === False) };
law 'under use fatal no test of a Failure throws, and each gives what the test of False gives', @words.head(8), -> $w { use fatal; my $on = 0; unless failing($w) { $on = 1 }; my $and = failing($w) && 1; my $pick = failing($w) ?? 1 !! 2; my $so = so failing($w); my $not = not failing($w); my $bang = !failing($w); my $ask = ?failing($w); my $def = defined failing($w);
    ('&&' => !$and.defined, 'unless' => $on == 1, '?? !!' => $pick == 2, 'so' => $so === False, 'not' => $not === True, '!' => $bang === True, '?' => $ask === False, 'defined' => $def === False) };
law 'a Failure kept or tested does not set $!', @payloads, -> $p { my sub f { fail $p }; $! = Nil; my @fails = f(), f(); my $kept = f(); my $one = $!.defined; my $tested = so $kept; .so for @fails; ('kept' => !$one, 'tested' => !$!.defined, 'a Failure' => so(@fails.all ~~ Failure)) };

my %throwing = '.self' => { .self }, '~' => { ~$_ }, '+' => { +$_ }, 'method' => { .chars }, 'sink' => { sink $_; 1 }, '.throw' => { .exception.throw };
law 'an unhandled Failure used as a value throws the very exception it holds', (%throwing.keys.sort X @ints.head(6)).map(*.List.item).List, -> $t { my ($how, $x) = $t.list; my $made = X::Law.new(n => $x); my $f = failing($made); my $e = exception-of { %throwing{$how}($f) }; $f.so; ('type' => $e ~~ X::Law, 'itself' => $e === $made, 'field' => $e.defined && $e.n === $x) };
law 'the methods that ask a Failure answer False, .not answers True, and each makes it handled', @payloads, -> $p { my @f = (^6).map({ failing($p) }); my $before = @f.map(*.handled).any.so; my @r = @f[0].not, @f[1].defined, @f[2].Bool, @f[3].so, !@f[4].not, not(@f[5]); ('before' => !$before, '.not' => @r[0] === True && @r[4] === False && @r[5] === True, '.defined' => @r[1] === False, '.Bool and .so' => @r[2] === False && @r[3] === False, 'after' => so(@f.map(*.handled).all)) };

done-laws;
