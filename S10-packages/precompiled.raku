# Laws behind roast/S10-packages/precompilation.t: modules that are compiled once and loaded again (recompiled.raku has the files that change)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-S10-precompiled-$*PID");
sub file($name, $text) { my $f = $dir.add($name); $f.parent.mkdir; $f.spurt("$text\n") }
my %files =
    'PreEx/C.rakumod' => 'package PreEx::C { }', 'PreEx/A.rakumod' => 'use PreEx::C; package PreEx::A { }', 'PreEx/B.rakumod' => 'use PreEx::C; package PreEx::B { }',
    'PreKinds.rakumod' => 'role PreRole[::T] { }; role PreFoo [ ] { }; role PreCurry does PreFoo[] { }; sub foo($bar) { Proxy.new( FETCH => sub (|) { }, STORE => sub (|) { } ) }; my @f = $(array[uint32].new(0,1)), $(array[uint32].new(3,4)); BEGIN $*KERNEL; BEGIN $*DISTRO; subset PreFile of Str; my PreFile $in = $?FILE;',
    'PreNever.rakumod' => "no precompilation;\nclass PreNever \{ \}", 'PreNeeds.rakumod' => 'need PreNever;',
    'PreTop.rakumod' => 'class PreTop { }', 'PreTop/C1.rakumod' => 'class PreTop::C1 { use PreTop; method foo(){} }', 'PreTop/C2.rakumod' => 'class PreTop::C2 { use PreTop; method bar(){} }',
    'PreInternA.rakumod' => 'my constant VALUE = array[uint32].new; sub a() is export { VALUE }', 'PreInternB.rakumod' => 'my constant VALUE = array[uint32].new; sub b() is export { VALUE }',
    'PreBroken.rakumod' => 'class PreBroken { blarg! };',
    'PreGen.rakumod' => 'unit module PreGen; sub gen-counter is export { my $foo = 0; sub counter { $foo++ } }', 'PreClosure.rakumod' => 'unit module PreClosure; use PreGen; our &my-counter is export; BEGIN { &my-counter = gen-counter; }',
    'PreNested.rakumod' => 'use PreNested::Inner; sub nested is export { PreNested::Inner.new.x }', 'PreNested/Inner.rakumod' => 'class PreNested::Inner { method x { 5 } }';
file(.key, .value) for %files;
# Modules that need each other in many ways, as Example2 of Roast.
my %twisty = A => 'U H', F => 'C K P', G => 'K', H => 'C', C => '', K => '', P => '', T => 'G P', U => 'T H';
file("PreTwist/{.key}.rakumod", .value.words.map({ "use PreTwist::$_;" }).join ~ " package PreTwist::{.key} \{ our \$x = '{.key}' \}") for %twisty;

sub ran(*@args) { my $p = run $*EXECUTABLE, '-I', $dir.Str, |@args, :out, :err; my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close); ($p.exitcode, $o, $e) }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { my ($status, $out, $err) = ran('-e', $program).list; ('status' => $status == 0, 'output' => same-str($out, $want), 'no word' => same-str($err, '')) } }

my @modules = flat <PreEx::C PreEx::A PreEx::B PreKinds PreTop PreTop::C1 PreTop::C2 PreGen PreNested PreNever PreNeeds>, %twisty.keys.sort.map({ "PreTwist::$_" }).eager.List;
my ($, $said, $) = ran('-e', 'my @*MODULES; for @*ARGS { my $u = $*REPO.need(CompUnit::DependencySpecification.new(:short-name($_))); say $_, " ", $u.precompiled, " ", $u.short-name, " ", $u.^name }', |@modules).list;
my %precompiled = $said.lines.map({ .words[0] => .words[1..*].join(' ') });
law 'every module that does not forbid it is compiled ahead, with all the modules it needs', @modules.List, -> $m { same-str(%precompiled{$m} // 'nothing', ($m eq any(<PreNever PreNeeds>) ?? 'False' !! 'True') ~ " $m CompUnit") };
gives 'modules used by two others, and in a maze, leave what the program used', (('use PreEx::A; use PreEx::B; .say for PreEx::.keys.sort;', "A\nB\nC\n"),
    ('use PreTwist::T; use PreTwist::G; use PreTwist::F; use PreTwist::A; use PreTwist::U; print $PreTwist::T::x, $PreTwist::G::x, $PreTwist::F::x, $PreTwist::A::x, $PreTwist::U::x', 'TGFAU'));
gives 'two classes in files that use a third keep their own methods and types', (('use PreTop::C1; use PreTop::C2; say PreTop::C1.^methods(:local)>>.name.grep(<foo bar>.any); use PreInternA; use PreInternB; say PreTop::C2.^methods(:local)>>.name.grep(<foo bar>.any); say a().WHAT =:= b().WHAT; use PreNested; say nested()', "(foo)\n(bar)\nTrue\n5\n"),);
gives 'a closure made while a module was compiled still counts when it is loaded', (('use PreClosure; (^5).map({ my-counter }).join(",").print', '0,1,2,3,4'),);
law 'a module that does not compile ends the program, and says so once', [1], -> $ { my ($status, $out, $err) = ran('-M', 'PreBroken', '-e', '').list; ('status' => $status != 0, 'output' => same-str($out, ''), 'once' => $err.comb('SORRY!').elems <= 2 && $err.comb('blarg').elems == 1) };

sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
clear($dir);
done-laws;
