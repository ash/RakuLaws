# Laws behind roast/S02-magicals/args.t, block.t, DISTRO.t, dollar_bang.t, dollar-underscore.t, env.t, file_line.t, GROUP.t,
# KERNEL.t, PERL.t, pid.t, progname.t, RAKU.t, sub.t, subname.t, USER.t and VM.t: what Roast itself writes, beside the laws
# of routine.raku, topic.raku and variables-in-use.raku.
my $line-here = $?LINE; my $line-next = 4
    + $?LINE;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- this file ----
law '$?LINE in a file is the line of the file, $?FILE, $*PROGRAM and PROCESS::<$PROGRAM> its path', (1,), -> $ {
    ('here' => equal($line-here, 4), 'in an expression of two lines' => equal($line-next, 9), '$?FILE' => ?($?FILE ~~ / 'S02-magicals' <[\/\\]> 'programs.raku' $ /), '$*PROGRAM' => ?($*PROGRAM ~~ / 'S02-magicals' <[\/\\]> 'programs.raku' $ /),
     'PROCESS' => ?(PROCESS::<$PROGRAM> ~~ / 'S02-magicals' <[\/\\]> 'programs.raku' $ /), 'name' => ?($*PROGRAM-NAME ~~ / 'programs.raku' $ /)) };

# ---- the system ----
law 'name, auth and version of each description of the system are there, and its gist and Str are the name', ('$*DISTRO' => 'Distro', '$*KERNEL' => 'Kernel', '$*VM' => 'VM', '$*RAKU' => 'Raku', '$*RAKU.compiler' => 'Compiler').map({ (.key, .value) }).List, -> $src, $class { my $o = EVAL $src;
    ('name' => ?($o.name ~~ /\w/), 'auth' => ?($o.auth ~~ /\w/), 'version' => ?$o.version && $o.version ~~ Version:D && $o.version.parts.elems > 0, 'gist' => ?($o.gist ~~ /\w/), 'Str' => $o.Str eq $o.name, 'class' => same-str($o.^name, $class)) };
law 'the kernel has a release, an architecture and a host name with something in them, and a whole number of bits', (1,), -> $ { ('release' => ?($*KERNEL.release ~~ /\w/), 'arch' => ?($*KERNEL.arch ~~ /\w/), 'hostname' => ?($*KERNEL.hostname ~~ /\w/), 'bits' => $*KERNEL.bits.WHAT === Int && $*KERNEL.bits %% 8 && $*KERNEL.bits > 0,
    'path-sep' => $*DISTRO.path-sep.chars == 1, 'is-win' => $*DISTRO.is-win.WHAT === Bool) };
law '$*USER and $*GROUP are allomorphs: their gist and that of their type can be asked for, in this order', (1,), -> $ { ($*USER, $*GROUP).map({ (.gist.chars > 0 && .WHAT.gist.starts-with('(') && +$_ >= 0 && .Str.chars > 0) }).all.so };

# ---- second processes ----
sub child(*@a, :@options) { my $p = run($*EXECUTABLE, |@options, '-e', |@a, :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ($out.subst("\r\n", "\n", :g), $err, $p.exitcode) }
law '@*ARGS of a program are the arguments it was given, after -e none by default', (
    ('print @*ARGS.raku', (), '[]'), ('print @*ARGS.join(q[, ])', ('1', '2', 'foo'), '1, 2, foo'), ('for @*ARGS[ 1 ..^ +@*ARGS ] { .say }; my @a = @*ARGS; for @a[ 1 ..^ +@*ARGS ] { .say };', ('1', 'two', 'three'), "two\nthree\ntwo\nthree\n")).List, -> $src, $args, $want {
    my ($out, $err, $status) = child($src, |$args); ('out' => same-str($out, $want), 'err' => same-str($err, ''), 'status' => equal($status, 0)) };
law 'a child process has a $*PID of its own, sees %*ENV, knows its signals at once, and its $*PROGRAM-NAME is no option of the compiler', (1,), -> $ { %*ENV<RAKULAWS_P> = 'def'; %*ENV<RAKULAWS_N> = 1;
    my ($out, $err, $status) = child(｢print join "|", $*KERNEL.signal('SIGHUP'), $*PID, %*ENV<RAKULAWS_P>, %*ENV<RAKULAWS_N>, $*PROGRAM-NAME｣, :options['-IGNOREME']); %*ENV<RAKULAWS_P RAKULAWS_N>:delete; my @o = $out.split('|');
    ('signal' => equal(+@o[0], +SIGHUP), 'PID' => @o[1] > 0 && @o[1] != $*PID, 'a string' => same-str(@o[2], 'def'), 'a number' => same-str(@o[3], '1'), 'name' => !@o[4].contains('IGNOREME'), 'err' => same-str($err, ''), 'status' => equal($status, 0)) };

# ---- %*ENV ----
law '%*ENV has something in it, is true as one item, and can be written, read and deleted by a literal key', (1,), -> $ { my $before = %*ENV<PUGS_ROCKS>:exists; %*ENV<PUGS_ROCKS> = 'Hello from subprocess'; my $read = %*ENV<PUGS_ROCKS>; my $there = %*ENV<PUGS_ROCKS>:exists; %*ENV<PUGS_ROCKS>:delete;
    ('keys' => +%*ENV.keys > 0, 'item' => ?$%*ENV, 'before' => !$before, 'read' => same-str($read, 'Hello from subprocess'), 'there' => $there, 'deleted' => ?(%*ENV<PUGS_ROCKS>:!exists), 'unknown' => ?(%*ENV<does_not_exist>:!exists)) };
law 'without the star there is no %ENV, $PID or @ARGS', ('%ENV', '$PID', '@ARGS', '%ENV<PATH>').List, -> $src { throws-a({ EVAL $src }, X::Undeclared) };

# ---- $_ and $! ----
law '$_ beside a formal parameter: usable in an inner block, and fresh in a sub', (
    (｢$_ = 42; my $r; for 1 -> $p { if 1 { $r = "$_" } }; $r｣, '42'), (｢$_ = 1; my $r; for 12 -> $a { if 1 { $r = $_.WHAT.^name } }; $r｣, 'Int'), (｢my $t = ''; $_ = 1; for 11,12 -> $a { if $_ == 1 { $t ~= "1 : $_|"; $_ = 2; } else { $t ~= "* : $_" } }; $t｣, '1 : 1|* : 2'),
    (｢$_ = 1; my @s; sub foo { @s.push: defined($_); $_ = 2; @s.push: $_ }; foo(); @s.push: $_; @s.join(' ')｣, 'False 2 1'), (｢my @m = 1..3; for @m { $_++ }; @m.join(' ')｣, '2 3 4')).List, -> $src, $want { same-str(EVAL($src), $want) };
law 'a block with an empty signature is refused its argument: the body does not run', (1,), -> $ { my $ran = 0; my @list = <a a a>; my $e = exception-of({ for @list -> { $ran++ } }); $e ~~ Exception && $ran == 0 };
law '$! after a try and after an EVAL that died, by the words of Roast', (1,), -> $ { my @got; $! = Nil; try { die "foo" }; @got.push: defined($!), ~$!, $!.WHAT ~~ Exception; try { 1 }; @got.push: $!.defined; $! = Nil; try { EVAL 'die("farewell")' }; @got.push: defined($!), ~$!, $!.WHAT ~~ Exception, defined($!.raku); try { 1; }; @got.push: !$!;
    alike(@got, [True, 'foo', True, False, True, 'farewell', True, True, True]) };

# ---- &?ROUTINE and &?BLOCK ----
law '&?ROUTINE and &?BLOCK with @_ and with a typed parameter', (3, 1, 0, 6).List, -> $n { my $want = [*] 1 .. $n; my $anon = sub { @_[0] < 2 ?? 1 !! @_[0] * &?ROUTINE(@_[0] - 1) }; my sub factorial { @_[0] < 2 ?? 1 !! @_[0] * &?ROUTINE(@_[0] - 1) }; my $block = -> Int $k { $k < 2 ?? 1 !! $k * &?BLOCK($k - 1) };
    ('sub' => equal(factorial($n), $want), 'anon' => equal($anon($n), $want), 'block' => equal($block($n), $want)) };
law '&?ROUTINE outside of any routine is an undeclared name, in a try too', ('&?ROUTINE', 'my $baz = try { &?ROUTINE.name };', '{ &?ROUTINE }()').List, -> $src { throws-a({ EVAL $src }, X::Undeclared::Symbols) };
law 'the name of a sub and of one in a package, and no name for an anonymous one', (1,), -> $ { alike(EVAL('sub foo { return &?ROUTINE.name }; my $bar = sub { &?ROUTINE.name }; (foo(), $bar())'), ('foo', '')) };
law 'return inside a block inside a sub: &?ROUTINE is the sub that returns', (1,), -> $ { my sub f() { my sub g() { if True { return &?ROUTINE.name } } }; same-str(f()(), 'g') };

# ---- more of the system ----
law 'a signal by its object, its name and its number is one Int, not 0', (SIGHUP, SIGINT, SIGTERM).List, -> $sig { my $n = $*KERNEL.signal($sig); ('Int' => $n ~~ Int:D, 'not 0' => $n != 0, 'name' => $*KERNEL.signal(~$sig) === $n, 'number' => $*KERNEL.signal($n) == $n && $*KERNEL.signal(+$n) == $n, 'in the list' => $*KERNEL.signals ~~ Positional && $*KERNEL.signals.elems > $n) };
law '$*PROGRAM-NAME may be declared anew with another value, and only there', (1,), -> $ { my $old = $*PROGRAM-NAME; my $in; { my $*PROGRAM-NAME = "coldfusion"; $in = $*PROGRAM-NAME }; same-str($in, 'coldfusion') && same-str($*PROGRAM-NAME, $old) };

done-laws;
