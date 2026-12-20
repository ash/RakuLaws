# Laws behind roast/S02-magicals/DISTRO.t, KERNEL.t, VM.t, PERL.t, RAKU.t, dollar_bang.t, dollar-underscore.t, env.t, args.t,
# pid.t, progname.t, block.t, sub.t and subname.t: what else the system describes, what sets $!, where a binding of $_
# reaches, %*ENV in use, and &?ROUTINE and &?BLOCK in closures, operators and regexes.
# Not covered: $?DISTRO, $?KERNEL, $?VM, $?PERL, $?RAKU and the signatures, which Rakudo does not have.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub str-is($got, $want) { $got.WHAT === Str ?? same-str($got, $want) !! Mismatch.new(:$got, :$want, :how('a Str')) }
my @ints  = ints(:n(60)).grep(*.abs < 2 ** 60).List;
my @small = (0 .. 12).List;
my @two   = (|((42, 43), (43, 42)), |pairs-of(@ints, @ints, :n(80)).grep({ .[0] != .[1] })).List;
my @words = words-domain(:n(40));

# ---- the system ----
sub text($x) { $x ~~ Str:D && $x.trim.chars > 0 }
law 'the distro and the kernel have a release, the distro and the VM a description', ('$*DISTRO.release', '$*DISTRO.desc', '$*KERNEL.release', '$*VM.desc').List, -> $src { text(EVAL $src) };
law 'the VM has a configuration, a prefix that is there, and names for what it precompiles to', [1], -> $ {
    ('config' => $*VM.config ~~ Associative && $*VM.config.elems > 0, 'prefix' => text(~$*VM.prefix) && (~$*VM.prefix).IO.d, 'ext' => text($*VM.precomp-ext), 'target' => text($*VM.precomp-target)) };
law '.raku and .gist of each of them tell its name',    ('$*DISTRO', '$*KERNEL', '$*VM', '$*RAKU', '$*RAKU.compiler').List, -> $src { my $o = EVAL $src; ('raku' => text($o.raku) && $o.raku.contains($o.name), 'class' => $o.raku.starts-with($o.^name), 'gist' => text($o.gist) && $o.gist.contains($o.name)) };
law 'the compiler has a name, an auth and a version',   [1], -> $ { my $c = $*RAKU.compiler; text($c.name) && text($c.auth) && $c.version ~~ Version:D && text(~$c.version) };
law '$*RAKU lists the kernels, distros and VMs it knows, the running ones among them', [1], -> $ {
    ('kernel' => $*KERNEL.name (elem) $*RAKU.KERNELnames, 'distro' => $*DISTRO.name (elem) $*RAKU.DISTROnames, 'VM' => $*VM.name (elem) $*RAKU.VMnames) };
law '$*KERNEL.signals has at each number its signal, or nothing', [1], -> $ { my @s = $*KERNEL.signals; ('only signals' => so @s.map({ $_ ~~ Signal || !$_.defined }).all, 'in place' => so @s.kv.map(-> $i, $s { !$s.defined || $*KERNEL.signal($s) == $i }).all, 'some' => @s.grep(*.defined).elems > 5) };
law 'a signal by its name with SIG, by its name without, by number and by itself', <HUP INT TERM KILL QUIT ALRM>, -> $n { my $want = +Signal::{"SIG$n"}; same($*KERNEL.signal($n), $want) && same($*KERNEL.signal("SIG$n"), $want) && same($*KERNEL.signal($want), $want) && same($*KERNEL.signal(Signal::{"SIG$n"}), $want) };

# ---- the process ----
law '@*ARGS can be assigned',                           int-lists(:n(30)), -> $l { my @was = @*ARGS; @*ARGS = $l.list; my $got = @*ARGS.List; @*ARGS = @was; alike($got, $l.List) };
law '$*PID cannot',                                     (1, 42, 0).List, -> $n { my $was = $*PID; throws-a({ $*PID = $n }, X::Assignment::RO) && $*PID == $was };
law 'the $* variables of the process are in PROCESS::', <$PROGRAM $IN $OUT $ERR $PID>, -> $n { PROCESS::{$n} === EVAL($n.subst('$', '$*')) };
law '$*PROGRAM-NAME can be given another value for a scope', @words, -> $w { sub seen() { $*PROGRAM-NAME }; my $was = seen(); my $in = do { my $*PROGRAM-NAME = $w; seen() }; $in eq $w && seen() eq $was };
law 'a copy of %*ENV has the same content and lives its own life', @words.head(20).List, -> $w { my %v = %*ENV; my $same = %v.elems == %*ENV.elems && so %v.keys.map({ %v{$_} eq %*ENV{$_} }).all; my $path = %*ENV<PATH>; %v<PATH> = $w; %v{"RAKULAWS_$w"} = $w;
    ('copy' => $same, 'changed' => %*ENV<PATH> eq $path, 'added' => !(%*ENV{"RAKULAWS_$w"}:exists), 'has them' => %v<PATH> eq $w) };
law 'a name nobody set is not in %*ENV, whether one asks for it or not', @words.head(20).List, -> $w { my $k = "RAKULAWS_UNSET_$w"; my $was = %*ENV.elems; !%*ENV{$k}.defined && !(%*ENV{$k}:exists) && %*ENV{$k} === Any && %*ENV.elems == $was };
law '%*ENV.gist and .raku show a variable and its value', @words.head(20).List, -> $w { %*ENV<ABC_RAKULAWS> = $w; my ($g, $r) = %*ENV.gist, %*ENV.raku; %*ENV<ABC_RAKULAWS>:delete; $g.contains('ABC_RAKULAWS') && $g.contains($w) && $r.contains('ABC_RAKULAWS') && $r.contains($w) };
law 'a child process gets the string of a value that is none', (1, 2.5, True, (1, 2)).List, -> $v { %*ENV<RAKULAWS_NS> = $v; my $out = run($*EXECUTABLE, '-e', 'print %*ENV<RAKULAWS_NS>', :out).out.slurp(:close); %*ENV<RAKULAWS_NS>:delete; same-str($out, ~$v) };

# ---- $! ----
class Thrown is Exception { has $.n; method message { "n is $!n" } }
my @errors = ('unknown method', { 1.nonexisting-method }, X::Method::NotFound), ('bad signature', { my &f = sub (Str $s) { $s }; f([1, 2]) }, Exception), ('too many arguments', { my &f = sub () { 1 }; f(1, 2) }, Exception), ('no candidate', { multi m(Str $x) { }; my &f = &m; f(1) }, X::Multi::NoMatch),
    ('div 0', { (1 div 0).Str }, X::Numeric::DivideByZero), ('/ 0', { (1 / 0).Str }, X::Numeric::DivideByZero), ('% 0', { (5 % 0).Str }, X::Numeric::DivideByZero), ('rw of a constant', { my &f = sub ($a is rw) { $a++ }; f(19) }, Exception), ('read-only', { my &f = sub ($a) { $a = 2 }; f(19) }, Exception),
    ('type check', { my Int $x = 'foo'.self }, X::TypeCheck::Assignment), ('not a number', { +'foo' + 1 }, X::Str::Numeric), ('a Failure', { (fail 'x').so; sink Failure.new('boom') }, Exception), ('die', { die 'boom' }, X::AdHoc), ('own class', { Thrown.new(n => 3).throw }, Thrown), ('EVAL', { EVAL '1 +' }, X::Comp), ('die in EVAL', { EVAL 'die "boom"' }, X::AdHoc), ('undeclared in EVAL', { EVAL 'nonesuch(1)' }, X::Undeclared::Symbols);
law 'try sets $! to the error, of any kind: an exception of its type, true, with a message and a .raku', @errors, -> $, &code, $type { $! = Nil; my $was = $!.defined; try { code() }; my $e = $!; ('before' => !$was, 'type' => $e ~~ $type && $e ~~ Exception, 'defined' => $e.defined, 'true' => ?$e && ($e ?? True !! False), 'message' => text($e.message), 'raku' => $type === X::TypeCheck::Assignment || text($e.raku)) };
law 'a signature that does not fit: the sub does not run', pairs-of(@ints, @words, :n(20)), -> $n, $w { my $called = 0; my &f = sub (Int $x) { $called++ }; try { f($w) }; my $failed = $!.defined; try { f($n, $n) }; $failed && $!.defined && $called == 0 };
law 'the string of $! is the message, from die in the block, in a sub, in an EVAL or in a try inside', @words, -> $w { my sub thrower { die $w }; my @got;
    try { die $w }; @got.push: "$!"; try { thrower }; @got.push: ~$!; try { EVAL "die '$w'" }; @got.push: ~$!; try { try { die $w }; @got.push: ~$!; 1 }; try { try { die $w }; die $! }; @got.push: ~$!; alike(@got, [$w xx 5]) };
law 'after a try that went well $! is false',            @words, -> $w { try { die $w }; my $first = ?$!; try { 1 }; $first && !$! && !$!.defined };

# ---- $_ ----
law 'binding $_ inside the block of any statement leaves the outer $_ alone', @two, -> $x, $y { my @got; my $n;
    $_ = $x; { $_ := $y }; @got.push: $_; if 1 { $_ := $y }; @got.push: $_; if 0 { } else { $_ := $y }; @got.push: $_; if 0 { } elsif 1 { $_ := $y }; @got.push: $_; unless 0 { $_ := $y }; @got.push: $_;
    $n = 1; while $n-- { $_ := $y }; @got.push: $_; $n = 0; until $n++ { $_ := $y }; @got.push: $_; loop ($n = 0; $n < 2; $n++) { $_ := $y }; @got.push: $_; alike(@got, [$x xx 8]) };
law 'binding $_ in the condition binds the $_ outside',  @two, -> $x, $y { my ($c, $d) = $y, $x; my @got; my $a;
    $_ := $d; if $_ := $c { }; @got.push: $_; $_ := $d; if 0 { } elsif $_ := $c { }; @got.push: $_; $_ := $d; $a = 0; while ($_ := $c) == $y && $a++ < 2 { }; @got.push: $_; $_ := $d; $a = 0; until ($_ := $c) != $y || $a++ > 2 { }; @got.push: $_;
    $_ := $d; ($_ := $c) if 1; @got.push: $_; alike(@got, [$y xx 5]) && $d == $x };
law 'a loop condition goes on with its own $_, whatever the body binds', (1 .. 12).list, -> $n { my ($w, $u, $d) = 0, 0, 0; $_ := $d; while $_++ < $n { my $b = 99; $_ := $b; $w++ }; my $e = 0; $_ := $e; until $_++ >= $n { my $b = 99; $_ := $b; $u++ }; equal($w, $n) && equal($u, $n) && $d == $n + 1 };
law 'for with a named parameter binds that and leaves $_, even when the body changes $_', int-lists(:n(40)), -> $l { $_ = 'mine'; my (@v, @t); for $l.list -> $v { @v.push: $v; @t.push: $_ }; $_ = 0; for $l.list -> $v { $_++ }; my $count = $_; ('parameter' => alike(@v, [|$l]), '$_' => @t.grep(* eq 'mine') == $l.elems, 'changed' => $count == $l.elems) };
law 'a variable bound to the outer $_ follows it, and for around leaves it bound', (|((30, 3),), |pairs-of(@ints, @small, :n(40))).List, -> $x, $n { my $a := $_; $_ = $x; for ^$n { $a++ }; $a == $x + $n && $_ == $x + $n && $_ =:= $a };

# ---- &?ROUTINE and &?BLOCK ----
sub fac($n) { [*] 1 .. $n }
law 'a sub or block made by a sub: &?ROUTINE and &?BLOCK are that one, with the variables it closed over', (|((4, 'a'),), |pairs-of(@small.grep(* > 0).List, @words, :n(40))).List, -> $n, $w { my @log;
    my sub plain($a)   { sub inner($k) { @log.push: $a; $k <= 1 ?? 1 !! $k * &?ROUTINE($k - 1) } }; my sub nested($a) { sub inner($k) { my $do = { @log.push: $a; $k <= 1 ?? 1 !! $k * &?ROUTINE($k - 1) }; $do() } }; my sub block($a) { -> $k { @log.push: $a; $k <= 1 ?? 1 !! $k * &?BLOCK($k - 1) } };
    |((&plain, 'sub'), (&nested, 'sub with a block'), (&block, 'block')).map(-> ($make, $name) { @log = (); my ($one, $two) = $make($w), $make('other'); my $r = $one($n); $name => $r == fac($n) && @log.elems == $n && so @log.map(* eq $w).all }) };
law '&?ROUTINE in an operator is the operator',          @small, -> $n { my sub postfix:<!!!>(Int $k) { $k < 2 ?? 1 !! $k * &?ROUTINE($k - 1) }; my sub prefix:<¡>(Int $k) { $k < 2 ?? 1 !! $k * &?ROUTINE($k - 1) }; my sub infix:<upto>($a, $b) { $a >= $b ?? $b !! $a + &?ROUTINE($a + 1, $b) };
    equal($n!!!, fac($n)) && equal(¡$n, fac($n)) && equal(0 upto $n, $n * ($n + 1) div 2) };
law '&?ROUTINE in a regex, a token or a rule is that regex', <a b z>, -> $c { my @seen; my regex foo { $c { @seen.push: &?ROUTINE } }; my token bar { $c { @seen.push: &?ROUTINE } }; my rule baz { $c { @seen.push: &?ROUTINE } };
    $c ~~ &foo; $c ~~ &bar; $c ~~ &baz; @seen.elems == 3 && @seen[0] === &foo && @seen[1] === &bar && @seen[2] === &baz };
law '&?ROUTINE.package is where the routine was declared', <Bar Bar::Baz Quux::A::B>, -> $p { state $n = 0; my $q = $p ~ 'Laws' ~ $n++; EVAL("package $q \{ our sub f \{ \&?ROUTINE.package.^name ~ '|' ~ \&?ROUTINE.name \}; \}; {$q}::f()") eq "$q|f" && EVAL('sub f { &?ROUTINE.package.^name }; f()') eq 'GLOBAL' };
law 'the signature of each description is a Blob, if only its type', ('$*DISTRO', '$*KERNEL', '$*VM', '$*RAKU', '$*RAKU.compiler').List, -> $src { (EVAL $src).signature ~~ Blob };
law 'the kernel names its hardware', [1], -> $ { text($*KERNEL.hardware) };

done-laws;
