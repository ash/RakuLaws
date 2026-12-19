# Laws behind roast/S02-magicals/sub.t, block.t, subname.t, file_line.t, pid.t, progname.t, env.t and the
# $*RAKU, $*PERL, $*DISTRO, $*KERNEL and $*VM files. What those say about one machine is not here.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The same Str. (`same` of Test::Laws compares with !=, which is for numbers.)
sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }

my @small = (0 .. 25).list;
my @names = words-domain(:n(60)).grep({ .chars > 2 }).map({ 'r' ~ $_ }).unique.list;

# ---- &?ROUTINE and &?BLOCK ----
law '&?ROUTINE is the routine it is written in: recursion without the name', @small, -> $n {
    sub fact($k) { $k < 2 ?? 1 !! $k * &?ROUTINE($k - 1) }
    my $anon = sub ($k) { $k < 2 ?? 1 !! $k * &?ROUTINE($k - 1) };
    equal(fact($n), [*] 1 .. $n) && equal($anon($n), [*] 1 .. $n) };
law '&?ROUTINE in a method is the method',            @small, -> $n {
    my class C { method down($k) { $k == 0 ?? 0 !! 1 + &?ROUTINE(self, $k - 1) }; method me { &?ROUTINE.name } }
    equal(C.down($n), $n) && str-is(C.me, 'me') };
law '&?BLOCK is the block it is written in',          @small, -> $n {
    my $sum = { $_ == 0 ?? 0 !! $_ + &?BLOCK($_ - 1) };
    my $fib = -> $k { $k < 2 ?? $k !! &?BLOCK($k - 1) + &?BLOCK($k - 2) };
    equal($sum($n), [+] 0 .. $n) && ($n > 18 || equal($fib($n), (0, 1, * + * ... *)[$n])) };
law '&?ROUTINE skips the blocks between it and the routine', @small, -> $n {
    sub outer($k) { my $r; if True { for 1 { $r = &?ROUTINE.name ~ $k } }; $r }; str-is(outer($n), "outer$n") };
law '&?ROUTINE is the same object as the named sub',  @small, -> $n { sub me() { &?ROUTINE }; me() === &me && me() ~~ Sub };
law 'the name of a routine is the name it was declared with', @names, -> $name {
    ('&?ROUTINE' => str-is(EVAL("sub $name \{ \&?ROUTINE.name \}; {$name}()"), $name), '.name' => str-is(EVAL("sub $name \{ \}; \&{$name}.name"), $name),
     'method' => str-is(EVAL("my class K \{ method $name \{ \&?ROUTINE.name \} \}; K.$name"), $name), 'anon' => str-is(EVAL("(sub \{ \&?ROUTINE.name \})()"), '')) };
law '&?ROUTINE outside any routine is an error',      [1], -> $ { !(try EVAL('&?ROUTINE')).defined };

# ---- $?LINE and $?FILE ----
law '$?LINE is the line it is written on',            pairs-of((0 .. 30).list, (0 .. 30).list, :n(120)), -> $before, $after {
    equal(EVAL("\n" x $before ~ '$?LINE' ~ "\n" x $after), $before + 1) };
law 'comments, pod and multi-line strings count their lines', (1 .. 30).list, -> $k {
    ('comments' => equal(EVAL("# c\n" x $k ~ '$?LINE'), $k + 1), 'string' => equal(EVAL("my \$s = '" ~ "x\n" x $k ~ "'; \$?LINE"), $k + 1),
     'pod' => equal(EVAL("=begin pod\n" ~ "text\n" x $k ~ "=end pod\n\$?LINE"), $k + 3), 'embedded' => equal(EVAL('#`(' ~ "\n" x $k ~ ') $?LINE'), $k + 1)) };
law 'two $?LINE on one line are equal; on following lines they differ by one', (0 .. 30).list, -> $k {
    my @l = EVAL("\n" x $k ~ "(\$?LINE, \$?LINE,\n\$?LINE,\n\n\$?LINE)"); alike(@l, [$k + 1, $k + 1, $k + 2, $k + 4]) };
law '$?LINE is an Int and $?FILE a Str naming this file', [1], -> $ { $?LINE ~~ Int && $?LINE > 0 && $?FILE ~~ Str && $?FILE.IO.basename eq 'routine.raku' };

# ---- the process ----
law '$*PID is a positive Int that does not change',   [1], -> $ { $*PID ~~ Int && $*PID > 0 && $*PID == $*PID };
law '$*PROGRAM-NAME and $*PROGRAM name the running script', [1], -> $ {
    $*PROGRAM-NAME ~~ Str && $*PROGRAM ~~ IO::Path && $*PROGRAM.basename eq 'routine.raku' && $*PROGRAM-NAME.IO.basename eq 'routine.raku' };
law '@*ARGS is an Array of Str',                      [1], -> $ { @*ARGS ~~ Array && so @*ARGS.all ~~ Str };
law '%*ENV is a hash of strings that can be written and read back', pairs-of(@names, strings(:n(40)).grep({ !.contains("\0") }), :n(100)), -> $k, $v {
    my $key = "RAKULAWS_$k"; my $before = %*ENV.elems;
    %*ENV{$key} = $v; my $read = %*ENV{$key} eq $v && (%*ENV{$key}:exists) && %*ENV.elems == $before + 1;
    %*ENV{$key}:delete; $read && !(%*ENV{$key}:exists) && %*ENV.elems == $before };
law 'a child process sees what was put in %*ENV',     (1 .. 3).list, -> $n { my $key = "RAKULAWS_CHILD_$n"; %*ENV{$key} = "value $n";
    my $out = run($*EXECUTABLE, '-e', "print \%*ENV<$key>", :out).out.slurp(:close); %*ENV{$key}:delete; str-is($out, "value $n") };

# ---- the objects that describe the system ----
my @systems = '$*RAKU', '$*DISTRO', '$*KERNEL', '$*VM';
law 'each has a name, an auth and a version',         @systems, -> $s { my $o = EVAL $s;
    ('name' => $o.name ~~ Str && $o.name.chars > 0, 'auth' => $o.auth ~~ Str, 'version' => $o.version ~~ Version, 'defined' => $o.defined) };
law 'each stringifies to its name, and its gist starts with the name', @systems, -> $s { my $o = EVAL $s;
    str-is($o.Str, $o.name) && $o.gist.starts-with($o.name) };
law '$*PERL is $*RAKU',                               [1], -> $ { $*PERL === $*RAKU || ($*PERL.name eq $*RAKU.name && $*PERL.version eqv $*RAKU.version) };
law '$*RAKU is Raku, and names its compiler',         [1], -> $ {
    $*RAKU.name eq 'Raku' && $*RAKU.version ~~ v6.* && $*RAKU.compiler.name ~~ Str && $*RAKU.compiler.version ~~ Version && $*RAKU.KERNELnames ~~ Positional };
law '$*KERNEL and $*DISTRO describe one machine',     [1], -> $ {
    ('bits' => $*KERNEL.bits == 32 | 64, 'arch' => $*KERNEL.arch ~~ Str, 'is-win' => $*DISTRO.is-win ~~ Bool, 'path-sep' => $*DISTRO.path-sep eq ($*DISTRO.is-win ?? ';' !! ':'),
     'release' => $*KERNEL.release ~~ Str, 'hostname' => $*KERNEL.hostname ~~ Str, 'signals' => $*KERNEL.signals ~~ Positional, 'cpu-cores' => $*KERNEL.cpu-cores ~~ Int && $*KERNEL.cpu-cores > 0) };
law 'a signal maps to its number and back',           (SIGINT, SIGTERM, SIGHUP, SIGKILL), -> $sig { $*KERNEL.signal($sig) == +$sig && $*KERNEL.signal($sig.key) == +$sig && $*KERNEL.signal(+$sig) == +$sig };

done-laws;
