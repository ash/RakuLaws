# Laws behind the parts of roast/S10-packages that load files: basic.t, scope.t, joined-namespaces.t, export.t, nested-use.t, use-with-class.t and require-and-use.t
# precompiled.raku has the laws about modules compiled ahead
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The modules, written into a directory of their own. (`no precompilation` only saves time.)
my $dir = $*TMPDIR.add("laws-S10-files-$*PID"); my $other = $dir.add('second');
my %files =
    'TenExports.rakumod' => 'unit module TenExports; our sub exported_foo is export { 42 }',
    'TenUser.rakumod' => 'module TenUser { use TenExports; our sub works { try { exported_foo() } == 42 } }',
    'TenLexical.rakumod' => 'module TenLexical { sub foo_packc() is export { 1 } }',
    'TenMoose.rakumod' => 'module TenMoose { sub lexically() is export { "moose!" } }',
    'TenPackage.rakumod' => 'package TenPackage { our sub ns { "TenPackage" }; our sub pkg { $?PACKAGE }; sub test_export is export { "party island" }; our package Our::Package { our sub pkg { $?PACKAGE } }; our sub get_our_pkg { Our::Package::pkg() }; our sub cant_see_pkg { return My::Package::pkg() }; { my package My::Package { our sub pkg { $?PACKAGE } }; our sub my_pkg { return My::Package::pkg() } } }',
    'TenFancy/Utilities.rakumod' => 'module TenFancy::Utilities { our sub lolgreet($who) is export(:lolcat) { "O HAI " ~ uc $who } }',
    'TenFoo.rakumod' => 'unit class TenFoo; method foo { "foo" }; sub ucfirst($thing) is export(:DEFAULT) { "overridden ucfirst" }; sub tc($thing) is export(:mine) { "overridden tc" }',
    'TenBar.rakumod' => 'use TenFoo; unit class TenBar is ::TenFoo; method bar { "bar" }',
    'TenFooBar.rakumod' => 'use TenBar; unit class TenFooBar is ::TenBar; method foobar { "foobar" }',
    'TenBaz.rakumod' => 'use TenFoo;',
    'TenClass.rakumod' => 'class TenStupid::Class { has $.attrib is rw; method setter($x) { $.attrib = $x }; method getter { $.attrib } }',
    'TenArray.rakumod' => 'unit module TenArray; sub array_init() is export { my @array; push @array, "just one element"; return ~@array }',
    'TenLoadMe.rakumod' => 'unit module TenLoadMe; sub loaded-me is export { "loaded" }',
    'TenInModule.rakumod' => 'module TenInModule { use TenLoadMe; our sub there { loaded-me() } }',
    'TenInClass.rakumod' => 'class TenInClass { use TenLoadMe; method there { loaded-me() } }',
    'TenOverride.rakumod' => 'module TenOverride { sub test_tc($y) is export(:DEFAULT) { tc($y) } }',
    'TenTop.rakumod' => 'use TenTop::a; class TenTop { method a { TenTop::a.^name } }', 'TenTop/a.rakumod' => 'class TenTop::a { }',
    'TenPrivate.rakumod' => 'class TenPrivate { use TenPrivate::B; method b { TenPrivate::B.new.get } }', 'TenPrivate/B.rakumod' => 'class TenPrivate::B { has $!foo is rw; method get { $!foo = 5; $!foo } }',
    'TenShadow.rakumod' => 'unit module TenShadow; our $debug = 1;', 'TenShadow.pm' => 'package Shadow; our $debug = 1; 1; this is no Raku;',
    'TenLoopA.rakumod' => 'unit class TenLoopA; use TenLoopB', 'TenLoopB.rakumod' => 'unit class TenLoopB; use TenLoopA';
for %files.kv -> $name, $text { my $f = $dir.add($name); $f.parent.mkdir; $f.spurt(($name.starts-with('TenLoop') ?? '' !! "no precompilation;\n") ~ "$text\n") }    # (Rakudo runs for ever in a circle of modules that are not precompiled)
$other.mkdir; $other.add('TenSecond.rakumod').spurt('unit module TenSecond; sub second is export { 2 }');

# What a program gives when it finds the modules of that directory, or the word dies.
sub result($program, $use = "use lib '$dir';") { my $r = try { my $v = EVAL("$use $program"); $v ~~ Failure ?? $v.sink !! ~$v }; $r // 'dies' }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { same-str(result($program), $want) } }

gives 'what a file exports is seen by the block that uses it and by no other', (
    ('use TenUser; TenUser::works()', 'True'), ('use TenUser; ::("&exported_foo")()', 'dies'), ('use TenUser; exported_foo()', 'dies'),
    ('{ use TenLexical; foo_packc() }', '1'), ('{ use TenLexical; foo_packc() }; ::("&foo_packc")()', 'dies'), ('{ use TenLexical; foo_packc() }; foo_packc()', 'dies'),
    ('sub moose { use TenMoose; lexically() }; (moose(), moose(), moose()).join(" ")', 'moose! moose! moose!'), ('sub moose { use TenMoose; lexically() }; moose(); lexically()', 'dies'));
gives 'a package in a file: its subs by the long name, its exports by the short one, its our packages and not its my ones', (
    ('use TenPackage; TenPackage::ns()', 'TenPackage'), ('use TenPackage; TenPackage::pkg() === TenPackage', 'True'), ('use TenPackage; test_export()', 'party island'), ('use TenPackage; ::("&ns")()', 'dies'), ('use TenPackage; ns()', 'dies'),
    ('use TenPackage; Our::Package::pkg()', 'dies'), ('use TenPackage; TenPackage::get_our_pkg() === TenPackage::Our::Package', 'True'), ('use TenPackage; TenPackage::get_our_pkg().^name', 'TenPackage::Our::Package'), ('use TenPackage; TenPackage::get_our_pkg() === (try ::("Package::Our::Package"))', 'False'),
    ('use TenPackage; TenPackage::cant_see_pkg()', 'dies'), ('use TenPackage; TenPackage::my_pkg().^name', 'TenPackage::My::Package'), ('use TenPackage; TenPackage::my_pkg() === (try ::("TenPackage::My::Package"))', 'False'), ('use TenPackage; TenPackage::My::Package::pkg()', 'dies'), ('use TenPackage; $?PACKAGE.^name', 'GLOBAL'));
gives 'a class can have the name of the package that a module file made', (('use TenFancy::Utilities; class TenFancy { method x { 5 } }; TenFancy.x', '5'), ('use TenFancy::Utilities; TenFancy::Utilities::lolgreet("me")', 'O HAI ME'));
gives 'classes in files, each using and extending the next', (
    ('require TenFoo; 1', '1'), ('require TenBar; 1', '1'), ('require TenFooBar; 1', '1'), |<foo bar foobar>.map(-> $m { ("require TenFooBar; ::('TenFooBar').new().$m", $m) }), |<foo bar foobar>.map(-> $m { ("use TenFooBar; TenFooBar.$m", $m) }), ('use TenBar; use TenBaz; use TenFoo; TenFoo.foo', 'foo'), ('use TenBaz; TenFoo.foo', 'dies'));
gives 'a class from a file is made, read, written and augmented as any other', (
    ('use TenClass; TenStupid::Class.new.defined', 'True'), ('use TenClass; my $o = TenStupid::Class.new(attrib => "a"); ($o.attrib, $o.getter).join', 'aa'), ('use TenClass; my $o = TenStupid::Class.new(attrib => "a"); $o.setter("b"); $o.attrib', 'b'), ('use TenClass; my $o = TenStupid::Class.new(attrib => "a"); $o.attrib = "c"; $o.attrib ~ $o.getter', 'cc'),
    ('use MONKEY-TYPING; use TenClass; augment class TenStupid::Class { method double { $.attrib ~ $.attrib } }; TenStupid::Class.new(attrib => "d").double', 'dd'), ('class TenLoader { method doit { use TenFoo; TenFoo.new.foo() } }; TenLoader.doit()', 'foo'), ('use TenFoo; class TenBar { method own { 1 } }; TenBar.own', '1'));
gives 'a module used inside a module, a class or a file beside it', (
    ('use TenInModule; TenInModule::there()', 'loaded'), ('use TenInClass; TenInClass.there', 'loaded'), ('use TenInClass; loaded-me()', 'dies'), ('use TenTop; TenTop.a', 'TenTop::a'), ('use TenTop; TenTop::a.^name', 'TenTop::a'), ('use TenExports; exported_foo()', '42'), ('use TenShadow; $TenShadow::debug', '1'),
    ('use TenArray; (array_init(), array_init(), array_init()).join("|")', 'just one element|just one element|just one element'));
gives 'a sub one module exports is not the sub another module calls', (('use TenFoo :mine; use TenOverride; test_tc("moin") ~ tc("moin")', 'Moinoverridden tc'), ('use TenOverride; use TenFoo :mine; test_tc("moin")', 'Moin'), ('use TenFoo; ucfirst("x")', 'overridden ucfirst'));
gives 'modules that use each other in a circle are refused', (('use TenLoopA; 1', 'dies'), ('use TenLoopB; 1', 'dies'), ('use TenExports; 1', '1'));

# use lib.
my @libs = ("'$dir'", "'$dir'.IO", "'$other', '$dir'.IO", "'$dir', '$other'.IO", "('$other'.IO, '$dir'.IO)", "\"$dir\"").List;
law 'use lib takes a string, an IO::Path, and a list of both', @libs, -> $l { same-str(result('use TenExports; exported_foo()', "use lib $l;"), '42') && (!$l.contains('second') || same-str(result('use TenSecond; second()', "use lib $l;"), '2')) };
law 'use lib with an empty string is X::LibEmpty, with "." it is accepted', ('', '.'), -> $l { my $e = exception-of { EVAL "use lib '$l'; 1" }; $l eq '' ?? $e ~~ X::LibEmpty !! !$e.defined };
law 'a class of the name of one the system uses does not disturb use', <CompUnit Distribution Routine Stash>, -> $n { !(exception-of { EVAL "my class $n \{ \}; use Test; 1" }).defined };

# A circle seen from outside, twice: the second time with what the first one left behind.
$dir.add('CirA.rakumod').spurt('unit class CirA; use CirB'); $dir.add('CirB.rakumod').spurt('unit class CirB; use CirA');
law 'a circle of modules ends the program with a message that says so, the second time too', (1, 2), -> $ { my $p = run $*EXECUTABLE, '-I', $dir.Str, '-e', 'use CirA; say "lives"', :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ('status' => $p.exitcode != 0, 'nothing said' => same-str($out, ''), 'message' => $err.lc.contains('circular')) };
law 'a module with a private attribute that is rw compiles without a word', [1], -> $ { my $p = run $*EXECUTABLE, '-I', $dir.Str, '-e', 'use TenPrivate; say "TenPrivate-OK " ~ TenPrivate.b', :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); same-str($out, "TenPrivate-OK 5\n") && !$err.contains('World.nqp') };
law 'use lib with a path says nothing', ("'$dir'.IO", "'$dir', '$other'.IO"), -> $l { my $p = run $*EXECUTABLE, '-e', "use lib $l; use TenExports", :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); $p.exitcode == 0 && same-str($out, '') && same-str($err, '') };

$dir.add('TenCount.rakumod').spurt('no precompilation; %*ENV<TEN_LOADED>++; sub EXPORT() { %*ENV<TEN_IMPORTED>++; Map.new }');
law 'a module is loaded once, and its EXPORT is called by every use', (1, 2, 3), -> $n { result('use TenCount; 1'); ('loaded' => equal(+%*ENV<TEN_LOADED>, 1), 'imported' => equal(+%*ENV<TEN_IMPORTED>, $n)) };

sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
clear($dir);
done-laws;
