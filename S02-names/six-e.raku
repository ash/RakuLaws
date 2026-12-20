# Laws behind roast/S02-names/pseudo-6e.t and SETTING-6e.t: what the pseudo-packages answer from language version 6.e on
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- MY:: ----

# The value of a program, or the exception, thrown or in a Failure.
sub found($code) { my $r; my $e = exception-of({ my \v = EVAL $code; if v ~~ Failure { $r = v.exception; v.so } else { $r = v } }); $e // $r }
# A name is declared in block number $at of $deep blocks, one inside the other, and asked for in the innermost.
my @forms = ('$x', 'my $x = 14', '$MY::x'), ('$x', 'my $x = 14', 'MY::<$x>'), ('$x', 'my $x = 14', 'MY::.{"\$x"}'), ('$x', 'my $x = 14', 'MY.WHO.{"\$x"}'), ('@x', 'my @x = 14', '@MY::x[0]'), ('@x', 'my @x = 14', 'MY::<@x>[0]'),
            ('class', 'my class A1 { our $pies = 14; method pies { 14 } }', 'MY::A1.pies'), ('class', 'my class A1 { our $pies = 14; method pies { 14 } }', 'MY::.{"A1"}.pies'), ('class', 'my class A1 { our $pies = 14; method pies { 14 } }', '$MY::A1::pies'), ('sub', 'my sub x { 14 }', '&MY::x()');
my @places = (1 .. 4).map(-> $deep { |(1 .. $deep).map(-> $at { ($deep, $at) }) });
sub nested($deep, $at, $declare, $ask) { my $code = "my \@got; $ask"; for (1 .. $deep).reverse -> $b { $code = ($b == $at ?? "$declare; " !! '') ~ ($b == $deep ?? $ask !! $code); $code = "do \{ $code }" if $b > 1 }; $code }
law 'MY:: finds a name in its own block and no name of a block around it', (@forms X @places).grep({ .[0][2] ne '$MY::A1::pies' || .[1][0] == .[1][1] }).list, -> ($f, ($deep, $at)) { my $got = found('use v6.e.PREVIEW; ' ~ nested($deep, $at, $f[1], $f[2])); $at == $deep ?? $got === 14 !! $got ~~ X::NoSuchSymbol };
law 'MY:: of a name that is nowhere is X::NoSuchSymbol', ('MY::Laws-A2', 'MY::.{"Laws-A2"}.spies', 'MY::<Laws-A2>.spies', '$MY::laws-a2', 'MY::.{"\$laws-a2"}').list, -> $code { found("use v6.e.PREVIEW; $code") ~~ X::NoSuchSymbol };

law 'a program put through EVAL is of the version of the program that does it', [1], -> $ { ('MY::' => found('my $x = 1; do { $MY::x }') ~~ X::NoSuchSymbol, 'sqrt' => EVAL('sqrt(-1)') === i, 'a range' => EVAL('(1 .. 0).Bool') === False) };

# ---- the root, OUR:: and what is not dynamic ----

my @named = |('our-var', 'laws-v1', 'x2').map({ ('$' ~ $_, 'on OUR') }), ('@laws-a', [1, 2]), ('$laws-n', 42), ('%laws-h', { a => 1 });
law 'a symbol put in OUR:: is seen from the root, with its value, and is one of the keys', @named, -> ($name, $v) { my $before = ::.keys.grep($name).elems; OUR::{$name} = $v;
    ('there' => (::{$name}:exists), 'value' => alike(::{$name}<>, $v<>), 'OUR' => alike(OUR::{$name}<>, $v<>), 'a key, once' => alike(::.keys.grep($name).List, ($name,)), 'not before' => $before == 0 || $name eq '') };
law 'the same with the name written out', [1], -> $ { OUR::<$our-laws> = 'on OUR'; (::<$our-laws>) eq 'on OUR' && (::<$our-laws>:exists) && (::<OUTERS>:exists) && alike(::.keys.grep('$our-laws').List, ('$our-laws',)) };
law 'the root has the names of the pseudo-packages', <OUTERS CALLERS MY OUR CORE PROCESS LEXICAL UNIT SETTING DYNAMIC>, -> $n { ::{$n}:exists };
sub of-callers() is raw { CALLERS::<$laws-symbol> }
sub of-dynamic() is raw { DYNAMIC::<$laws-symbol> }
sub kind($x) { my $k = $x ~~ Failure ?? $x.exception.^name !! $x; $x.so if $x ~~ Failure; $k }
law 'DYNAMIC:: and CALLERS:: give a Failure with X::Symbol::NotDynamic for a variable that is not dynamic, and the value of one that is', (42, 'text', 0).list, -> $v {
    my @plain = do { my $laws-symbol = $v; (kind(of-callers), kind(of-dynamic), kind(DYNAMIC::<$laws-symbol>)) }; my @dynamic = do { my $laws-symbol is dynamic = $v; (kind(of-callers), kind(of-dynamic)) };
    ('CALLERS' => @plain[0] eqv 'X::Symbol::NotDynamic', 'DYNAMIC' => @plain[1] eqv 'X::Symbol::NotDynamic', 'DYNAMIC in the same block' => @plain[2] eqv 'X::Symbol::NotDynamic', 'a dynamic one' => alike(@dynamic.List, ($v, $v))) };

# ---- CORE:: ----

# A routine of CORE::, an argument, and the four moments at which it can be bound to a constant: Roast's is not(False).
my @routines = ('not', 'False', True), ('not', '5', False), ('abs', '-3', 3), ('uc', '"ab"', 'AB'), ('chars', '"four"', 4), ('so', '1', True);
my $serial = 0;
my %when = 'plain' => -> $f, $a, $n { "our constant \&$n = CORE::<\&$f>; $n\($a)" }, 'in EVAL' => -> $f, $a, $n { "EVAL q«our constant \&$n = CORE::<\&$f>; $n\($a)»" },
           'in BEGIN' => -> $f, $a, $n { "BEGIN our constant \&$n = CORE::<\&$f>; $n\($a)" }, 'in BEGIN EVAL' => -> $f, $a, $n { "BEGIN EVAL q«our constant \&$n = CORE::<\&$f>; $n\($a)»" };
law 'the routines of CORE:: are there at compile time too', (@routines X %when.keys.sort).list, -> ($r, $w) { my $n = 'laws-' ~ ('a' .. 'z')[$serial++ % 26] ~ '-' ~ ('a' .. 'z')[$serial div 26]; (EVAL %when{$w}($r[0], $r[1], $n)) === $r[2] };
law 'CORE::v6c, v6d and v6e are the cores of the versions', <c d e>, -> $r { ('CORE-SETTING-REV' => same-str(~EVAL("CORE::v6{$r}::CORE-SETTING-REV"), $r),) };
law 'PseudoStash is a class of 6.c and another of 6.e', <c e>, -> $r { same-str(~EVAL("CORE::v6{$r}::PseudoStash.^ver"), "6.$r") };

# ---- modules and programs of three versions ----
# Programs and modules of the language versions 6.c, 6.d and 6.e. The modules are written into a directory of our own; each
# program is a child process that prints one line "name: answer" for every question.
my $dir = $*TMPDIR.add("laws-six-e-S02-names-$*PID"); $dir.mkdir; END { if $dir.e { .unlink for $dir.dir(test => { .ends-with('.raku') || .ends-with('.rakumod') }); clean($dir) } }
sub clean($d) { for $d.dir { .d ?? clean($_) !! .unlink }; $d.rmdir }
my %use = c => 'use v6.c;', d => 'use v6.d;', e => 'use v6.e.PREVIEW;';
my @rev = <c d e>;
sub answers($name, $program) { my $f = $dir.add("$name.raku"); $f.spurt($program); my $p = run($*EXECUTABLE, '-I', $dir.absolute, $f.absolute, :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    my %a; for $out.lines.grep(*.contains(': ')) { my ($k, $v) = .split(': ', 2); %a{$k} = $v }; %a{'(errors)'} = $err.lines.head(3).join(' | '); %a }
sub asked(%a, $k, $want) { %a{$k}:exists ?? same-str(%a{$k}, ~$want) !! Mismatch.new(got => "no answer: %a<(errors)>", want => ~$want) }
# A module calls back in three ways; CLIENT:: in what it calls is the module. Its own functions ask for their client, the program.
my $module = q:to/END/;

unit module LawsNames$_;
sub simple$_(&code) is export { code }
sub in-map$_(&code) is export { <a>.map({ code }).eager }
sub in-callback$_(&code) is export { simple$_(&code) }
sub stash$_ is export { MY:: }
sub client-revision$_ is export { CLIENT::LEXICAL::<CORE-SETTING-REV> }
sub client-package$_ is export { CLIENT::LEXICAL::<$?PACKAGE> }
END
$dir.add("LawsNames$_.rakumod").spurt(%use{$_} ~ $module.subst('$_', $_, :g)) for @rev;
my @ways = <simple in-map in-callback>;
my %asked = @rev.map(-> $main { $main => answers("names-$main", (%use{$main}, |@rev.map({ "use LawsNames$_;" }), 'my $rev; my $pkg;', 'sub report { $pkg := CLIENT::LEXICAL::<$?PACKAGE>; $rev = CLIENT::CORE::<CORE-SETTING-REV> }',
    'module Foo { our $crev; our $cpkg; our sub report { $cpkg = CLIENT::LEXICAL::<$?PACKAGE>; $crev = CLIENT::CORE::<CORE-SETTING-REV> } }',
    |(@rev X @ways).map(-> ($r, $w) { "try \{ $w$r\(\&report); say '$w $r revision: ', ~\$rev; say '$w $r package: ', \$pkg.^name }; try \{ $w$r\(\&Foo::report); say '$w $r revision in a module: ', ~\$Foo::crev; say '$w $r package in a module: ', Foo::<\$cpkg>.^name };" }),
    |@rev.map({ "try say 'client of $_ revision: ', ~client-revision$_\(); try say 'client of $_ package: ', client-package$_\().^name;" }),
    |($main eq 'e' ?? ('proto sub core-of(|) {*}; multi sub core-of(CORE::v6c::PseudoStash $p) { "c " ~ $p.^ver }; multi sub core-of(CORE::v6e::PseudoStash $p) { "e " ~ $p.^ver };', |@rev.map({ "try say 'stash $_: ', core-of(stash$_);" })) !! ())).join("\n")) });
law 'CLIENT:: of a routine that a module calls is the module: its revision and its package', (('e',) X @rev X @ways).list, -> ($main, $r, $w) {
    ('revision' => asked(%asked{$main}, "$w $r revision", $r), 'package' => asked(%asked{$main}, "$w $r package", "LawsNames$r"), 'revision in a module' => asked(%asked{$main}, "$w $r revision in a module", $r), 'package in a module' => asked(%asked{$main}, "$w $r package in a module", "LawsNames$r")) };
law 'CLIENT:: of a routine of a module is the program that calls it', (@rev X @rev).list, -> ($main, $r) { ('revision' => asked(%asked{$main}, "client of $r revision", $main), 'package' => asked(%asked{$main}, "client of $r package", 'GLOBAL')) };
law 'a stash is of the PseudoStash of the version of its code, 6.d having that of 6.c, and is dispatched by it', @rev, -> $r { my $v = $r eq 'e' ?? 'e' !! 'c'; asked(%asked<e>, "stash $r", "$v 6.$v") };

# SETTING::, and some number of OUTER:: after it, reaches a routine of CORE that the program has hidden under its own.
my %setting = answers('setting', (%use<e>, 'use MONKEY-SEE-NO-EVAL;', 'sub not($x) { $x }; sub abs($x) { "mine" }; my $path;', 'for ^20 -> $n { my $c = "SETTING" ~ "::OUTER" x $n; if (try &::($c)::not(False)) === True { $path = $c; last } }',
    'say "found: ", $path.defined; say "top: ", &::($path)::not(False); say "abs: ", &::($path)::abs(-3);', 'say "EVAL: ", EVAL("my \$p = \"$path\"; \&::(\$p)::not(False)");', 'my $f = EVAL(q|-> $fn { $fn() }|); say "called from EVAL: ", $f({ &CALLER::($path)::not(False) });', 'say "mine: ", not(False);').join("\n"));
law 'SETTING::, with OUTER:: after it, leads to the routines of CORE: from the top, from an EVAL and from a block called by one', ('found' => True, 'top' => True, 'abs' => 3, 'EVAL' => True, 'called from EVAL' => True, 'mine' => False).list, -> (:key($k), :value($v)) { asked(%setting, $k, $v) };

done-laws;
