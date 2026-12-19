# Laws behind roast/S04-phasers/begin.t, check.t, init.t, end.t, multiple.t, ascending-order.t,
# descending-order.t, rvalue.t, interpolate.t and in-eval.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @counts = (0 .. 6).list;
my @ints   = flat small-ints(:max(9)), ints(:n(15));

# Generated programs: up to seven phasers of the three compile-time kinds, each followed
# by a line of ordinary code, all appending to one string.
my @kinds = <BEGIN CHECK INIT>;
my @programs = (^40).map({ [ (^rnd(8)).map({ one-of(@kinds) }) ].item }).list;

sub source(@phasers) {
    'my $t = ""; ' ~ @phasers.kv.map(-> $i, $kind { "$kind \{ \$t ~= '{$kind.substr(0, 1)}$i ' \}; \$t ~= 'r$i '; " }).join ~ '$t'
}
# BEGIN as soon as it is parsed, in order; CHECK when compiling ends, in reverse order;
# INIT when running starts, in order; then the ordinary code. The `my $t = ""` is ordinary
# code too: it runs after the phasers and would wipe what they wrote, so the programs
# declare the variable first and never assign to it.
sub model(@phasers) {
    my @p = @phasers.kv.map(-> $i, $kind { $kind => $i });
    flat @p.grep(*.key eq 'BEGIN').map({ "B{.value}" }),
         @p.grep(*.key eq 'CHECK').reverse.map({ "C{.value}" }),
         @p.grep(*.key eq 'INIT').map({ "I{.value}" }),
         @p.map({ "r{.value}" })
}

law 'BEGIN in order, then CHECK in reverse order, then INIT in order, then the code', @programs, -> @p {
    my $got = EVAL source(@p).subst('my $t = "";', 'my $t;');
    same-str(($got // '').trim, model(@p).join(' ')) };
law 'a BEGIN, CHECK or INIT in a loop of n iterations fires once, also when n is 0', (@kinds X @counts).map(*.List.item).list, -> $t {
    my ($kind, $n) = $t.list;
    my $got = EVAL "my \$c; my \$runs = 0; for ^$n \{ $kind \{ \$c++ \}; \$runs++ \}; (\$c, \$runs)";
    ('phaser' => equal($got[0], 1), 'body' => equal($got[1], $n)) };
law 'a BEGIN, CHECK or INIT in a sub that is never called still fires', @kinds, -> $kind {
    my $got = EVAL "my \$c; sub never \{ $kind \{ \$c++ \} \}; \$c";
    equal($got, 1) };
law 'BEGIN, CHECK and INIT have a value, computed once and given every time', (@kinds X @ints).map(*.List.item).list, -> $t {
    my ($kind, $x) = $t.list;
    my $got = EVAL "my \$made; my \&f = \{ $kind \{ \$made++; $x * 2 \} \}; (f(), f(), f(), \$made)";
    ('value' => alike($got[0, 1, 2], ($x * 2, $x * 2, $x * 2)), 'once' => equal($got[3], 1)) };
law 'the statement form of a phaser has the value the block form has', (@kinds X @ints).map(*.List.item).list, -> $t {
    my ($kind, $x) = $t.list;
    equal(EVAL("my \$v = $kind $x + 1; \$v"), EVAL("my \$v = $kind \{ $x + 1 \}; \$v")) && equal(EVAL("my \$v = $kind $x + 1; \$v"), $x + 1) };
law 'BEGIN can call built-in routines and methods', words-domain(:n(30)), -> $w {
    same-str(EVAL("BEGIN \{ uc '$w' \}"), $w.uc) && same-str(EVAL("BEGIN '$w'.uc"), $w.uc) };
law 'a phaser in a string that interpolates fires at its own time, not when the string is made', @counts, -> $n {
    my $got = EVAL 'my $t; my @s; for ^' ~ $n ~ ' { @s.push: "{ BEGIN { $t ~= "B"; "b" } }{ INIT { $t ~= "I"; "i" } }" }; ($t, @s.join)';
    ('fired' => same-str($got[0], 'BI'), 'strings' => same-str($got[1], 'bi' x $n)) };
law 'a closure made by EVAL: BEGIN and CHECK fired at the EVAL, INIT once before its first run', @counts, -> $n {
    my $h = '';
    my $handle;
    EVAL '$handle = { $h ~= "1"; CHECK { $h ~= "C" }; INIT { $h ~= "I" }; BEGIN { $h ~= "B" }; $h ~= "2" }';
    my $compiled = $h;
    $handle() for ^$n;
    ('compile' => ?($compiled eq 'BC' | 'BCI'), 'INIT before the runs' => ?($h ~~ /^ BC I? [12]* $/),
     'INIT once' => equal(+$h.comb('I'), ($n || $compiled eq 'BCI') ?? 1 !! 0), 'runs' => same-str($h.subst('I', ''), 'BC' ~ '12' x $n)) };
law 'END is not a value', [1], -> $x {
    !(try EVAL 'my $end_val = END { 3 }; $end_val').defined };

# END fires when the program ends, so these run a program each.
my @end-programs = (^8).map({ [ (^(1 + rnd(4))).map({ one-of(<END say exit>) }) ].item }).list;
sub end-source(@steps) {
    @steps.kv.map(-> $i, $s { $s eq 'END' ?? "END \{ print 'E$i ' \}; " !! $s eq 'say' ?? "print 'r$i '; " !! "exit; " }).join
}
sub end-model(@steps) {
    my @all  = @steps.kv.map(-> $i, $s { $s => $i });
    my $stop = @all.first(*.key eq 'exit', :k) // @all.elems;
    flat @all.head($stop).grep(*.key eq 'say').map({ "r{.value}" }), @all.grep(*.key eq 'END').reverse.map({ "E{.value}" })
}
law 'END blocks fire after the program, in reverse order, also after exit, also those not yet reached', @end-programs, -> @steps {
    my $proc = run $*EXECUTABLE, '-e', end-source(@steps), :out, :err;
    my $out = $proc.out.slurp(:close);
    $proc.err.slurp(:close);
    same-str($out.trim, end-model(@steps).join(' ')) };

done-laws;
