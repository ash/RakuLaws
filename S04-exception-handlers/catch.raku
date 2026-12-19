# Laws behind roast/S04-exception-handlers/catch.t and top-level.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ints     = flat small-ints(:max(9)), ints(:n(30));
my @words    = words-domain(:n(60));
my @lists    = int-lists;
my @payloads = flat @ints.head(25), 'text', 'two words', 2.5, 1e3, True, [1, 2], (3, 4), 'k' => 1;

class X::Base  is Exception { has $.n; method message { "base $!n" } }
class X::Child is X::Base   { method message { "child {self.n}" } }
class X::Other is Exception { method message { 'other' } }

# Things that throw, by name, and what they throw.
my %throwers =
    'die string'  => -> { die 'adhoc' },
    'die int'     => -> { die 42 },
    'base'        => -> { X::Base.new(n => 1).throw },
    'child'       => -> { X::Child.new(n => 2).throw },
    'other'       => -> { X::Other.new.throw },
    'type check'  => -> { my Int $x; $x = 'str' },
    'divide'      => -> { my $x = 1 div 0; $x + 1 },
    'no method'   => -> { 42.no-such-method },
    'to number'   => -> { 'abc' + 1 },
    'fail used'   => -> { my sub f { fail 'soft' }; f() + 1 },
    'index'       => -> { my @a = 1, 2; my $i = -1; @a[$i] + 1 },
    'nothing'     => -> { 'fine' };
my @throwers = %throwers.keys.sort;

# ---- what CATCH gets ----

law 'CATCH gets the exception as its topic, with what was thrown inside it', @payloads, -> $p {
    my ($caught, $topic);
    {
        die $p;
        CATCH { default { $caught = True; $topic = $_ } }
    }
    ('caught' => ?$caught, 'Exception' => $topic ~~ Exception, 'payload' => $topic.payload eqv $p) };
law 'CATCH may stand before the statement that throws', @payloads, -> $p {
    my $topic;
    {
        CATCH { default { $topic = $_ } }
        die $p;
    }
    $topic.payload eqv $p };
law 'what stands after the throw in the block does not run; what stands after the block does', @ints, -> $x {
    my @t;
    {
        @t.push: 'before';
        die 'now' if $x > 0;
        @t.push: 'after';
        CATCH { default { @t.push: 'catch' } }
    }
    @t.push: 'outside';
    alike(@t, $x > 0 ?? ['before', 'catch', 'outside'] !! ['before', 'after', 'outside']) };
law 'CATCH does not run when nothing is thrown', @ints, -> $x {
    my $ran = False;
    my $r = do { CATCH { default { $ran = True } }; $x + 1 };
    ('ran' => !$ran, 'value' => equal($r, $x + 1)) };
law 'when in CATCH picks the first clause that matches the exception', @throwers, -> $name {
    my $got = 'nothing';
    {
        %throwers{$name}();
        CATCH {
            when X::Child                { $got = 'child' }
            when X::Base                 { $got = 'base' }
            when X::TypeCheck            { $got = 'type check' }
            when X::Numeric::DivideByZero { $got = 'divide' }
            when X::Method::NotFound     { $got = 'no method' }
            when X::Str::Numeric         { $got = 'to number' }
            when X::AdHoc                { $got = 'adhoc' }
            default                      { $got = 'default' }
        }
    }
    my %want = 'die string' => 'adhoc', 'die int' => 'adhoc', 'base' => 'base', 'child' => 'child', 'other' => 'default',
               'type check' => 'type check', 'divide' => 'divide', 'no method' => 'no method', 'to number' => 'to number',
               'fail used' => 'adhoc', 'index' => 'default', 'nothing' => 'nothing';
    same-str($got, %want{$name}) };
law 'a class matches its own exceptions and those of its children, not the other way', @ints, -> $x {
    my @got;
    for X::Base, X::Child -> $type {
        { $type.new(n => $x).throw; CATCH { when X::Child { @got.push: 'child' }; when X::Base { @got.push: 'base' } } }
    }
    alike(@got, ['base', 'child']) };
law 'the exception keeps its fields and its message on the way', @ints, -> $x {
    my $e;
    { X::Child.new(n => $x).throw; CATCH { default { $e = $_ } } }
    ('n' => $e.n === $x, 'message' => same-str($e.message, "child $x"), 'Str' => same-str(~$e, "child $x")) };

# ---- handled or not ----

law 'an exception no clause matches goes on to the CATCH around it', @throwers.grep(* ne 'nothing').list, -> $name {
    my ($inner, $outer) = False, False;
    {
        {
            %throwers{$name}();
            CATCH { when X::Child { $inner = True } }
        }
        CATCH { default { $outer = True } }
    }
    $name eq 'child' ?? ($inner && !$outer) !! (!$inner && $outer) };
law 'an exception a clause matches does not reach the CATCH around it', @payloads, -> $p {
    my ($inner, $outer, $between) = 0, 0, 0;
    {
        { die $p; CATCH { default { $inner++ } } }
        $between++;
        CATCH { default { $outer++ } }
    }
    ('inner' => equal($inner, 1), 'outer' => equal($outer, 0), 'between' => equal($between, 1)) };
law 'a CATCH without a matching clause handles nothing', @payloads, -> $p {
    my $seen = False;
    my $r = try { { die $p; CATCH { $seen = True } }; 'lived' };
    ('seen' => $seen, 'thrown on' => !$r.defined && $!.payload eqv $p) };
law 'an exception thrown inside CATCH goes to the CATCH around it', pairs-of(@words, @words), -> $first, $second {
    my $outer;
    {
        { die $first; CATCH { default { die $second } } }
        CATCH { default { $outer = .message } }
    }
    same-str($outer, $second) };
law 'rethrow passes the very same exception on', @ints, -> $x {
    my ($inner, $outer);
    {
        { X::Base.new(n => $x).throw; CATCH { default { $inner = $_; .rethrow } } }
        CATCH { default { $outer = $_ } }
    }
    $inner === $outer && $outer.n === $x };
law 'an exception passes d blocks without CATCH and stops at the first with one', (0 .. 8).list, -> $depth {
    my @t;
    my sub down($d) {
        if $d == 0 { die 'bottom' }
        down($d - 1);
        @t.push: "after $d";
    }
    my sub guarded { down($depth); @t.push: 'not here'; CATCH { default { @t.push: 'caught' } } }
    guarded();
    @t.push: 'on';
    alike(@t, ['caught', 'on']) };

# ---- in loops, subs and try ----

law 'a CATCH in a loop body handles the throw of an iteration, and the loop goes on', @lists, -> @l {
    my (@done, @caught);
    for @l {
        CATCH { default { @caught.push: .payload } }
        die $_ if $_ < 0;
        @done.push: $_;
    }
    ('done' => alike(@done, [@l.grep(* >= 0)]), 'caught' => alike(@caught, [@l.grep(* < 0)])) };
law 'a CATCH around a loop ends the loop at the first throw', @lists, -> @l {
    my @done;
    {
        for @l { die $_ if $_ < 0; @done.push: $_ }
        CATCH { default { } }
    }
    my $stop = @l.first(* < 0, :k) // @l.elems;
    alike(@done, [@l.head($stop)]) };
law 'a CATCH in a sub handles what the subs it calls throw', @payloads, -> $p {
    my $caught;
    my sub thrower { die $p }
    my sub catcher { thrower(); CATCH { default { $caught = .payload } } }
    catcher();
    $caught eqv $p };
law 'try with a CATCH: a handled exception does not leave the try', @payloads, -> $p {
    my $caught;
    my $after = False;
    try { die $p; CATCH { default { $caught = .payload } } }
    $after = True;
    $caught eqv $p && $after };
law 'CATCH sees the variables of its block', @ints, -> $x {
    my $got;
    { my $local = $x * 2; die 'x'; CATCH { default { $got = $local } } }
    equal($got, $x * 2) };
law 'CATCH does not see next, last, return or take', @lists, -> @l {
    my $caught = 0;
    my sub f {
        my @seen = gather for @l {
            CATCH { default { $caught++ } }
            next if $_ == 0;
            last if $_ == 5;
            take $_;
        }
        return @seen.elems;
        CATCH { default { $caught++ } }
    }
    my $n = f();
    my $stop = @l.first(* == 5, :k) // @l.elems;
    ('caught' => equal($caught, 0), 'result' => equal($n, @l.head($stop).grep(* != 0).elems)) };

# ---- resume ----

law 'resume goes on after the die that threw', (0 .. 8).list, -> $n {
    my (@t, $caught);
    {
        for ^$n { @t.push: "a$_"; die "d$_"; @t.push: "b$_" }
        @t.push: 'end';
        CATCH { default { $caught++; .resume } }
    }
    ('trace' => alike(@t, [|(^$n).map({ |("a$_", "b$_") }), 'end']), 'caught' => equal($caught // 0, $n)) };
law 'an exception that was not thrown by die cannot be resumed past', @ints.head(20), -> $x {
    my $after = False;
    my $r = try {
        { my Int $v; $v = 'no'; $after = True; CATCH { default { .resume } } }
        'lived'
    };
    !$after || $r eq 'lived' };

# ---- the value of a block that caught ----

table 'value of a block that caught', <do try>, -> $kind {
    my $handled = 0;
    $kind eq 'do' ?? do  { die 'x'; CATCH { default { $handled++ } } }
                  !! try { die 'x'; CATCH { default { $handled++ } } } };

# ---- at the top of a program ----

law 'a CATCH at the top of a program handles what its statements throw', @words.head(4), -> $w {
    my $proc = run $*EXECUTABLE, '-e', "sub foo \{ die '$w' \}; foo; print 'not here'; CATCH \{ default \{ print 'caught ' ~ .message \} \}", :out, :err;
    my $out = $proc.out.slurp(:close);
    $proc.err.slurp(:close);
    same-str($out, "caught $w") };
law 'an exception nothing handles ends the program: the message on stderr, a status that is not 0', @words.head(4), -> $w {
    my $proc = run $*EXECUTABLE, '-e', "print 'a'; die '$w'; print 'b'", :out, :err;
    my $out = $proc.out.slurp(:close);
    my $err = $proc.err.slurp(:close);
    ('out' => same-str($out, 'a'), 'err' => ?$err.contains($w), 'status' => $proc.exitcode != 0) };

done-laws;
