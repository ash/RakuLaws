# Laws behind the parts of roast/S11-modules that load files with use and need: export.t, gh2979.t, import-tag.t, importing.t, lexical.t, need.t, nested.t, rakulib.t, runtime.t and versioning.t
# require.raku has the laws about require, export.raku those about modules declared in the program
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-S11-files-$*PID");
my %files =
    'ElvFoo.rakumod' => q[unit module ElvFoo; sub foo is export(:DEFAULT) { 'Foo::foo' }; sub bar is export(:DEFAULT, :others) { 'Foo::bar' }; sub baz is export(:MANDATORY) { 'Foo::baz' }; sub bop is export { 'Foo::bop' }; sub qux is export(:others) { 'Foo::qux' }; multi waz() is export { 'Foo::waz' }; multi gaz() is export(:others) { 'Foo::gaz1' }; multi gaz($x) is export(:others) { 'Foo::gaz2' }],
    'ElvInner.rakumod' => q[unit module ElvInner; sub foo is export(:DEFAULT) { 'Inner::foo' }; sub bar is export { 'Inner::bar' }; sub baz is export(:MANDATORY) { 'Inner::baz' }; our sub oursub { 'Inner::oursub' }],
    'ElvEmpty.rakumod' => 'class ElvEmpty { }',
    'ElvEnum.rakumod' => 'enum ElvE::D <Date>;',
    'ElvOwn.rakumod' => 'use ElvVars; our @b; our %b; our $b; sub b { }; multi EXPORT { Map.new(ElvVars::EXPORT::ALL::, "@bar" => @b, "%bar" => %b, "\$bar" => $b, "\&bar" => &b) }',
    'ElvVars.rakumod' => 'unit module ElvVars; our @foo is export; our %foo is export; our $foo is export; sub foo is export { }',
    'ElvRuntime.rakumod' => "::GLOBAL.WHO<ElvCreated> := Metamodel::PackageHOW.new_type(name => 'ElvCreated');",
    'ElvA/A.rakumod' => 'module ElvA::A { use ElvA::B; our sub d { ElvA::B::D.new } }', 'ElvA/B.rakumod' => 'unit module ElvA::B; role B { }; class D does ElvA::B::B { };',
    'ElvA.rakumod' => 'use ElvB; class ElvA { has ElvB $.x; method it { "A" } }', 'ElvB.rakumod' => 'use ElvB::Grammar; class ElvB { method foo { "method foo" } }', 'ElvB/Grammar.rakumod' => "grammar ElvB::Grammar \{ token TOP \{ 'B' \} \}",
    'ElvRoleA.rakumod' => 'use ElvRoleB; unit role ElvRoleA;', 'ElvRoleB.rakumod' => 'unit role ElvRoleB;',
    'ElvLoop/A.rakumod' => 'use ElvLoop::B; class ElvLoop::A { }', 'ElvLoop/B.rakumod' => 'use ElvLoop::A; class ElvLoop::B { }',
    'ElvMain.rakumod' => 'unit class ElvMain;', 'ElvMain/Nested.rakumod' => 'use ElvMain; use ElvMain; unit class ElvMain::Nested;',
    'ElvFirst.rakumod' => 'use ElvFirst::Nested; class ElvFirst::OtherNested { method foo(ElvFirst::Nested $b) { }; method bar(ElvFirst::OtherNested $b) { } }; class ElvFirst { method foo(ElvFirst::Nested $b) { }; method bar(ElvFirst $b) { 7 } }', 'ElvFirst/Nested.rakumod' => 'unit class ElvFirst::Nested;',
    'ElvInside.rakumod' => 'class ElvInside::OtherNested { use ElvInside::Nested; method foo(ElvInside::OtherNested $b) { }; method bar(ElvInside::Nested $b) { } }; class ElvInside { use ElvInside::Nested; method foo(ElvInside::Nested $b) { }; method bar(ElvInside $b) { 7 } }', 'ElvInside/Nested.rakumod' => 'unit class ElvInside::Nested;',
    'ElvBack/Ends.rakumod' => 'use ElvBack::End::AST; use ElvBack::End::GNUC;', 'ElvBack/Grammar.rakumod' => 'unit class ElvBack::Grammar;', 'ElvBack/End/AST.rakumod' => 'use ElvBack::Grammar; unit class ElvBack::End::AST;', 'ElvBack/End/GNUC.rakumod' => 'use ElvBack::Grammar; unit class ElvBack::End::GNUC;',
    'ElvPlusA.rakumod' => 'class ElvPlusA { has $.a; multi sub infix:<+>(ElvPlusA $x, ElvPlusA $y) is export { ElvPlusA.new(:a($x.a + $y.a)) } }', 'ElvPlusB.rakumod' => 'use ElvPlusA; class ElvPlusB { has $.b; multi sub infix:<+>(ElvPlusB $x, ElvPlusB $y) is export { ElvPlusB.new(:b($x.b + $y.b)) } }',
    'ElvMulti.rakumod' => 'unit module ElvMulti; sub foo(Str $a) is export { }; multi sub bar(Str $a) is export { "a Str" }',
    'ElvAlias.rakumod' => 'class ElvReal { method who { "real" } }; sub EXPORT(|) { { "ElvBar" => ElvReal } }',
    'ElvSeam.rakumod' => 'unit module ElvSeam; our %is = ' ~ <Str:D Str:U Array[Str] Hash[Str] Hash[Hash[Str]] Array[Str:D] Hash[Str:D] Hash[Hash[Str:D]] Array[Str:U] Hash[Str:U] Hash[Hash[Str:U]]>.map({ "'$_' => (-> Mu \$data \{ \$data ~~ $_ \})" }).join(', ') ~ ';';
for %files.kv -> $name, $text { my $f = $dir.add($name); $f.parent.mkdir; $f.spurt(($name.starts-with('ElvLoop') ?? '' !! "no precompilation;\n") ~ "$text\n") }    # (Rakudo runs for ever in a circle of modules that are not precompiled)

sub result($program) { my $r = try { my $v = EVAL("use lib '$dir'; $program"); $v ~~ Failure ?? $v.sink !! ~$v }; $r // 'dies' }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { same-str(result($program), $want) } }

# The subs of ElvFoo, what they give and the tags that bring them.
my %subs = 'foo()' => ('Foo::foo', <DEFAULT ALL>), 'bar()' => ('Foo::bar', <DEFAULT others ALL>), 'baz()' => ('Foo::baz', <DEFAULT others ALL MANDATORY none>), 'bop()' => ('Foo::bop', <DEFAULT ALL>), 'qux()' => ('Foo::qux', <others ALL>), 'waz()' => ('Foo::waz', <DEFAULT ALL>), 'gaz()' => ('Foo::gaz1', <others ALL>), 'gaz(1)' => ('Foo::gaz2', <others ALL>);
law 'use brings the subs of the tags asked for and the MANDATORY ones, each works, and the others are not there', (%subs.keys.sort X ('', ':DEFAULT', ':others', ':ALL', ':MANDATORY')).map(*.List).List, -> $call, $tag { my ($text, $tags) = %subs{$call}.list; my $has = so $tags.grep($tag eq '' ?? 'DEFAULT' !! $tag.substr(1));
    ('called' => same-str(result("use ElvFoo $tag; $call"), $has ?? $text !! 'dies'), 'defined' => same-str(result("use ElvFoo $tag; (try \&{$call.subst(/'(' .* /, '')}).defined"), $has ?? 'True' !! 'dies'), 'outside the block' => same-str(result("\{ use ElvFoo $tag \}; $call"), 'dies')) };
gives 'an imported multi joins those of the program',  (('use ElvFoo; multi waz($x) { "wazhere" }; waz() ~ " " ~ waz(1)', 'Foo::waz wazhere'), ('use ElvMulti; multi sub bar(Int $a) { "an Int" }; bar("x") ~ bar(1)', 'a Stran Int'));
law 'a tag the file does not have is X::Import::NoSuchTag, with the package and the tag', <NoSucTag other all>, -> $tag { my $e = exception-of { EVAL "use lib '$dir'; use ElvFoo :$tag;" }; ('type' => $e ~~ X::Import::NoSuchTag, 'tag' => $e ~~ X::Import::NoSuchTag && same-str($e.tag, $tag), 'package' => $e ~~ X::Import::NoSuchTag && same-str(~$e.source-package, 'ElvFoo')) };
gives 'what comes in a block goes with it: subs and classes', (('my $x; { use ElvFoo; $x = foo() }; $x', 'Foo::foo'), ('{ use ElvFoo }; foo()', 'dies'), ('{ use ElvFoo; foo() }; &foo', 'dies'), ('{ use ElvEmpty; my ElvEmpty $foo; $foo.^name }', 'ElvEmpty'), ('{ use ElvEmpty; my ElvEmpty $foo }; my ElvEmpty $bar; 1', 'dies'));
gives 'need loads a module and brings none of its names', (('need ElvInner; ElvInner::oursub()', 'Inner::oursub'), ('need ElvInner; foo()', 'dies'), ('use ElvInner; foo()', 'Inner::foo'));
law 'a name that need did not bring is X::Undeclared::Symbols', <foo bar baz>, -> $n { throws-a({ EVAL "use lib '$dir'; need ElvInner; {$n}()" }, X::Undeclared::Symbols) };
gives 'exported and handed on, a variable is in the container it was declared with', flat(<foo bar>).map(-> $n { |('@' => 'Array', '%' => 'Hash', '$' => 'Scalar', '&' => 'Sub').map({ ("use ElvOwn; {.key}$n.VAR.^name", .value) }) }).List;
gives 'sub EXPORT names what is brought, a type too', (('use ElvAlias; my class Baz { has ElvBar $.bar }; Baz.new(bar => ElvBar.new).bar.who', 'real'), ('use ElvAlias; ElvBar.^name', 'ElvReal'), ('use ElvEnum; 1', '1'), ('use ElvEnum; ElvE::D::Date.key', 'Date'));
gives 'an operator from each of two files', (('use ElvPlusB; use ElvPlusA; (ElvPlusB.new(:b(5)) + ElvPlusB.new(:b(2))).b', '7'), ('use ElvPlusB; use ElvPlusA; (ElvPlusA.new(:a(5)) + ElvPlusA.new(:a(1))).a', '6'), ('use ElvPlusB; use ElvPlusA; (ElvPlusB.new(:b(5)) + ElvPlusB.new(:b(2))).^name', 'ElvPlusB'), ('use ElvPlusB; 1 + 2', '3'));
law 'no candidate of an imported multi: X::Multi::NoMatch, whose message names the signatures', ('{ 1 }', '(1, 2).list', '$one, $one', '|(3, 4)'), -> $args { my $e = exception-of { EVAL "use lib '$dir'; use ElvMulti; my \$one = 1; bar($args)" }; $e ~~ X::Multi::NoMatch && $e.message.contains('none of these signatures match') };

# Modules in directories.
gives 'modules in directories: A::A, A and B beside each other, none hidden by another', (
    ('use ElvA::A; 1', '1'), ('use ElvA::A; use ElvA::B; ElvA::B::D ~~ ElvA::B::B', 'True'), ('use ElvA::A; use ElvA::B; ElvA::B::D.new().defined', 'True'), ('use ElvA; ElvA.new().it', 'A'), ('use ElvA; use ElvB; ElvA.new(x => ElvB.new).x.foo', 'method foo'), ('use ElvRoleA; 1', '1'), ('class TestImportInClass { use ElvA::B; method doit { ElvA::B::D.new() } }; TestImportInClass.doit().^name', 'ElvA::B::D'),
    ('use ElvLoop::A; 1', 'dies'), ('use ElvFirst; ElvFirst.bar(ElvFirst)', '7'), ('use ElvFirst; ElvFirst::Nested.^name', 'ElvFirst::Nested'), ('use ElvInside; ElvInside.bar(ElvInside)', '7'), ('use ElvMain::Nested; my ElvMain::Nested $foo; $foo.^name', 'ElvMain::Nested'),
    ('use ElvBack::Ends; use ElvBack::End::AST; use ElvBack::End::GNUC; ElvBack::End::.keys.sort.join(" ")', 'AST GNUC'), ('use ElvRoleA; use ElvRoleB; class MyFu does ElvRoleB { }; MyFu ~~ ElvRoleB', 'True'), ('use ElvA::B; ElvA::B::D ~~ ElvA::B::B', 'True'));
gives 'a package made while the module runs does not disturb its loading', (('use ElvRuntime; 1', '1'), ('use ElvRuntime; use ElvEmpty; ElvEmpty.^name', 'ElvEmpty'));
gives 'a module is loaded by use inside EVAL though it forbids precompilation', (("EVAL q[use lib '$dir'; use ElvEmpty; ElvEmpty.^name]", 'ElvEmpty'),);

# A type in the module and the same type in the program are one.
my %made = 'Str:D' => '"foo"', 'Str:U' => 'Str', 'Array[Str]' => 'Array[Str].new("A", "B")', 'Hash[Str]' => 'Hash[Str].new({ak => "ak"})', 'Hash[Hash[Str]]' => 'Hash[Hash[Str]].new({akk => Hash[Str].new: { ak => "ak" }})', 'Array[Str:D]' => 'Array[Str:D].new("A", "B")', 'Hash[Str:D]' => 'Hash[Str:D].new({ak => "ak"})', 'Hash[Hash[Str:D]]' => 'Hash[Hash[Str:D]].new({akk => Hash[Str:D].new: { ak => "ak" }})',
    'Array[Str:U]' => 'Array[Str:U].new(Str, Str)', 'Hash[Str:U]' => 'Hash[Str:U].new({ak => Str})', 'Hash[Hash[Str:U]]' => 'Hash[Hash[Str:U]].new({akk => Hash[Str:U].new: { ak => Str }})';
my %same = EVAL("use lib '$dir'; use ElvSeam; my %r; " ~ %made.map({ "for \%ElvSeam::is.kv -> \$t, &is \{ \%r\{'{.key} ' ~ \$t\} = is({.value}) \};" }).join(' ') ~ ' %r');
law 'a parametrised type made in the program is that of the module, and no other', (%made.keys.sort X %made.keys.sort).map(*.List).List, -> $value, $type { my $wider = $value.contains(':D') && $type eq $value.subst(':D', '', :g) || $value.contains(':U') && $type eq $value.subst(':U', '', :g); $value eq $type ?? %same{"$value $type"} === True !! $wider ?? %same{"$value $type"}.defined !! %same{"$value $type"} === False };

# Programs of their own.
sub ran($cwd, *@args) { my $p = run $*EXECUTABLE, |@args, :out, :err, :cwd($cwd); my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close); ($p.exitcode, $o, $e) }
law 'RAKULIB that is empty does not make the current directory a place for modules', [1], -> $ { my ($status, $out, $) = ran($dir, '-e', 'BEGIN { q{ElvCwd.rakumod}.IO.spurt(q{package { say q{all your base} }}); %*ENV<RAKULIB> = q{} }; use ElvCwd').list; $status != 0 && same-str($out, '') };
for <c d> { $dir.add("ElvRev_$_.rakumod").spurt("use v6.$_; unit module ElvRev_$_; sub core-revision is export \{ CORE-SETTING-REV \}; sub raku-version is export \{ BEGIN \$*RAKU.version \}") }
law 'a module has the revision it asks for, whatever the program that loads it asks for', (<c d> X <c d> X <use require>).map(*.List).List, -> $program, $module, $how { my $load = "$how ElvRev_$module" ~ ($how eq 'require' ?? ' <&core-revision &raku-version>' !! ''); my ($status, $out, $err) = ran($dir, '-I', $dir.Str, '-e', "use v6.$program; $load; say core-revision; say raku-version; \{ say EVAL('$load; core-revision'); say EVAL('$load; raku-version') \}").list;
    ('status' => $status == 0, 'silent' => same-str($err, ''), 'revision and version' => same-str($out, "$module\nv6.$module\n$module\nv6.$module\n")) };

sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
clear($dir);
done-laws;
