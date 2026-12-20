# Laws behind roast/S11-modules/export.t, import.t, import-tag.t, import-multi.t, importing.t and lexical.t, with modules declared in EVAL
# Not covered: everything that loads a file: need.t, nested.t, rakulib.t, re-export.t, require.t, runtime.t, gh2979.t, versioning.t, and the `use` parts of the files above
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Runs a program in which M~ stands for a module and x~ for a symbol (~~ stays as it is). Each program gets
# names no other has: Rakudo does not let two modules of one process export the same name (a skip in import-multi.t).
my $programs = 0;
sub program($src) { my $n = ++$programs; EVAL $src.subst(/ <!after '~'> '~' <!before '~'> /, "_$n", :g) }

# A module of six subs, each exported with some tags, exported plainly (no tags), or not exported (undefined),
# and a list of tags to import.
my @tags = <DEFAULT MANDATORY one two three>;
sub some-tags() { given rnd(8) { when 0 { Any }; when 1 { ().List }; default { my @t = @tags.grep({ rnd(3) == 0 }); @t ?? @t.List !! (one-of(@tags),) } } }
my @modules = (^40).map({ my @t = (^6).map({ my $t = some-tags; $t.item }); (@t.List, ('ALL', 'DEFAULT', 'one', 'two', 'three').grep({ rnd(3) == 0 }).eager.List) }).List;
sub source(@t) { 'my module M~ { ' ~ @t.kv.map(-> $i, $t { "our sub f{$i}~() " ~ ($t.defined ?? 'is export' ~ ($t.elems ?? '(' ~ $t.map({ ":$_" }).join(', ') ~ ')' !! '') !! '') ~ " \{ $i \}" }).join('; ') ~ ' }' }
# A sub with no tags is exported as DEFAULT; everything exported is in ALL; MANDATORY comes with any import.
sub tags-of($t) { $t.defined ?? ($t.elems ?? (|$t, 'ALL') !! ('DEFAULT', 'ALL')).unique.List !! () }
sub known(@t) { @t.map({ |tags-of($_) }).unique.List }
sub visible(@t, @import) { my @want = @import || ('DEFAULT',); (^@t).grep(-> $i { ?tags-of(@t[$i]).first({ $_ eq 'MANDATORY' || $_ eq any(@want) }) }).List }

law 'an import brings the subs of its tags, the MANDATORY ones, and no others', @modules, -> $t, $ask { my @import = $ask.grep({ $_ eq any(known($t)) });
    my $got = program(source($t) ~ '; import M~ ' ~ @import.map({ ":$_" }).join(' ') ~ '; (^6).grep(-> $i { ::("\&f{$i}~").defined }).List'); alike($got.List, visible($t, @import)) };
law 'what is imported is the routine in EXPORT, and works', @modules.head(15).List, -> $t, $ { my @has = (^6).grep({ $t[$_].defined }); !@has || so(program(source($t) ~ '; import M~ :ALL; (' ~ @has.map({ "\&f{$_}~ === \&M~::EXPORT::ALL::f{$_}~ && f{$_}~() == $_" }).join(', ') ~ ',)').all) };
law 'a routine is the same one in each of its tags', @modules.head(15).List, -> $t, $ { my @has = (^6).map(-> $i { |tags-of($t[$i]).map({ "\&M~::EXPORT::{$_}::f{$i}~ === \&M~::EXPORT::ALL::f{$i}~" }) }); !@has || so(program(source($t) ~ '; (' ~ @has.join(', ') ~ ',)').all) };
# Roast asks for this too, and has it as todo for Rakudo.
law 'an exported our sub is the sub of the module itself', @tags, -> $tag { so program("my module M~ \{ our sub f~ is export(:$tag) \{ 1 \} \}; \&M~::f~ === \&M~::EXPORT::{$tag}::f~") };
law 'a tag holds nothing that was not given it', @modules.head(15).List, -> $t, $ { my @known = known($t); !@known || so(program(source($t) ~ '; (' ~ @known.map({ "M~::EXPORT::<$_>.WHO.keys.elems" }).join(', ') ~ ',)').list Z== @known.map(-> $k { (^6).grep({ $k eq any(tags-of($t[$_])) }).elems })) };
law 'a tag the module does not have is X::Import::NoSuchTag', @modules.head(8).List, -> $t, $ { my $e = exception-of { program(source((|$t.head(5), ('one',))) ~ '; import M~ :nowhere; 1') }; ('type' => $e ~~ X::Import::NoSuchTag, 'tag' => $e.?tag eq 'nowhere', 'module' => $e.source-package.Str.starts-with('M_')) };
law 'an import lasts to the end of its block', (0 .. 4).list, -> $i { program("my module M~ \{ sub f~ is export \{ $i \} \}; my \$in = do \{ import M~; f~() \}; \$in") == $i && throws-a({ program("my module M~ \{ sub f~ is export \{ $i \} \}; \{ import M~; f~() \}; f~()") }) };
law 'importing by two tags is importing once', (0 .. 4).list, -> $i { ('together' => equal(program("my module M~ \{ sub f~ is export(:a, :b) \{ $i \} \}; import M~ :a, :b; f~()"), $i), 'in two imports' => equal(program("my module M~ \{ sub f~ is export(:a, :b) \{ $i \} \}; import M~ :a; import M~ :b; f~()"), $i)) };

# What can be exported.
law 'constants, our variables, types and operators are exported as well', (1 .. 6).list, -> $i { my &in = -> $decl, $use { program("my module M~ \{ $decl \}; import M~; $use") };
    ('constant' => equal(in("constant c~ is export = $i", 'c~'), $i), '$' => equal(in("our \$v~ is export = $i", '$v~'), $i), '@' => equal(in("our \@v~ is export = ^$i", '@v~.elems'), $i), 'class' => equal(in("our class T~ is export \{ method m \{ $i \} \}", 'T~.m'), $i),
     'role' => equal(in('our role T~[$p] is export { method m { $p } }', "my class C~ does T~[$i] \{ \}; C~.m"), $i), 'enum' => equal(in("our enum E~ is export (one~ => $i)", 'one~.value'), $i)) };
law 'an exported operator parses where it is imported', (1 .. 3).list, -> $i { equal(program("my module M~ \{ sub infix:<avg~>(\$a, \$b) is export \{ (\$a + \$b) / 2 \} \}; import M~; $i avg~ {$i + 2}"), $i + 1) };
law 'a my variable cannot be exported', ('$', '@', '%'), -> $sigil { my $e = exception-of { program("my module M~ \{ my {$sigil}v~ is export \}") }; $e ~~ X::Comp::Trait::Scope && $e.scope eq 'my' && $e.subtype eq 'export' };
law 'an imported variable is the variable of the module', (1 .. 6).list, -> $i { program("my module M~ \{ our \$v~ is export = 0; our sub get \{ \$v~ \} \}; import M~; \$v~ = $i; M~::get()") == $i };

# Multis.
law 'imported candidates join those already there', (0 .. 4).list, -> $i { my ($a, $b) = program("my module M~ \{ multi sub f~(Int \$x) is export \{ \"Int \$x\" \} \}; import M~; multi sub f~(Str \$x) \{ \"Str \$x\" \}; (f~($i), f~('$i'))").list; same-str($a, "Int $i") && same-str($b, "Str $i") };
law 'with a proto in the module, before the import, or in both places', (('proto sub f~(Mu) is export {*}', ''), ('', 'proto sub f~(Mu) {*}; multi sub f~(Str $x) { "Str $x" };'), ('proto sub f~(Mu) is export {*}', 'proto sub f~(Mu) {*}; multi sub f~(Str $x) { "Str $x" };')), -> $in, $before {
    my $src = "$before my module M~ \{ $in; multi sub f~(Int \$x) is export \{ \"Int \$x\" \} \}; import M~;"; same-str(program("$src f~(7)"), 'Int 7') && (!$before || same-str(program("$src f~('a')"), 'Str a')) };
law 'a candidate that is not exported does not come, and the wrong type is still refused', (0 .. 4).list, -> $i { throws-a({ program("my module M~ \{ multi sub f~(Int \$x) is export \{ 1 \}; multi sub g~(Int \$x) \{ 2 \} \}; import M~; g~($i)") }) && throws-a({ program("my module M~ \{ multi sub f~(Int \$x) is export \{ 1 \} \}; import M~; f~('$i')") }) };

# The stash of all that is exported, and the kinds of things Roast exports besides those above.
law 'EXPORT::ALL holds every exported symbol, and is EXPORT::<ALL>', @modules.grep({ .[0].grep(*.defined) }).head(15).List, -> $t, $ { my ($is, $stash, $keys) = program(source($t) ~ '; (M~::EXPORT::ALL ~~ M~::EXPORT::<ALL>, M~::EXPORT::ALL:: ~~ Stash, M~::EXPORT::ALL::.keys.sort.List)').list;
    ('the same' => $is === True, 'Stash' => $stash === True, 'names' => alike($keys.map(*.subst(/ '_' \d+ $/, '')).List, (^6).grep({ $t[$_].defined }).map({ "\&f$_" }).List)) };
law 'an exported role group comes with all its roles', (1 .. 4).list, -> $i { my @r = program("my module M~ \{ role R~ is export \{ method bar \{ 'default' \} \}; role R~[\$p] is export \{ method bar \{ \"got \$p\" \} \} \}; import M~; my class C~ does R~ \{ \}; my class D~ does R~[$i] \{ \}; (R~.HOW ~~ Metamodel::ParametricRoleGroupHOW, C~.new.bar, D~.new.bar)").list;
    ('group' => @r[0] === True, 'plain' => same-str(@r[1], 'default'), 'with an argument' => same-str(@r[2], "got $i")) };
law 'a trait of one\'s own stands beside is export', ('is awesome is export', 'is export is awesome'), -> $traits { my @r = program("my role A~ \{ \}; my module M~ \{ multi sub trait_mod:<is>(Routine \$r, :\$awesome!) \{ \$r does A~ \}; sub f~ $traits \{ 'f' \}; sub g~ is export \{ 'g' \} \}; import M~; (\&f~ ~~ A~, f~(), \&g~ ~~ A~)").list;
    ('trait' => @r[0] === True, 'export' => same-str(@r[1], 'f'), 'another' => @r[2] === False) };
law 'an imported type is known in the block of the import and not after it', <class role grammar>, -> $kind { my $decl = "my module M~ \{ our $kind T~ is export \{ \} \};";
    ('inside' => program("$decl my \$in = do \{ import M~; T~.^name \}; \$in").starts-with('M_'), 'after' => throws-a({ program("$decl \{ import M~; T~ \}; my T~ \$x; 1") })) };

# More of what Roast asks.
law 'an exported method is still a method, with its default', (1 .. 4).list, -> $i { my @r = program("my class M~ \{ method bar~(\$baz = 'default') is export \{ return \$baz \} \}; my \$a = M~.new; (\$a.bar~, \$a.bar~('got $i'), M~.bar~)").list; same-str(@r[0], 'default') && same-str(@r[1], "got $i") && same-str(@r[2], 'default') };
law 'a constant that is exported comes, one that is not does not', (1 .. 5).list, -> $i { equal(program("my module M~ \{ constant pub~ is export = $i; constant priv~ = 23 \}; import M~; pub~"), $i) && throws-a({ program("my module M~ \{ constant pub~ is export = $i; constant priv~ = 23 \}; import M~; priv~") }, X::Undeclared::Symbols) };
law 'the exception of an export that is refused tells what, where and what would do', ('$v', '@v', '%v'), -> $v { my $e = exception-of { EVAL "module Refuses \{ my $v is export = 42 \}" }; $e ~~ X::Comp::Trait::Scope && same-str($e.type, 'is') && same-str($e.subtype, 'export') && same-str($e.declaring, 'variable') && same-str($e.scope, 'my') && same-str($e.supported.join(' '), 'our') };
law 'an exported sub is called by its name and through EXPORT::ALL, the latter with empty parentheses after is export too', (0 .. 3).list, -> $i { my @r = program("my module M~ \{ sub f~ is export \{ 'f$i' \}; sub g~ is export() \{ 'g$i' \} \}; import M~; (f~(), M~::EXPORT::ALL::f~(), \&M~::EXPORT::ALL::f~ =:= \&M~::EXPORT::DEFAULT::f~, M~::EXPORT::ALL::g~())").list; same-str(@r[0], "f$i") && same-str(@r[1], "f$i") && @r[2] === True && same-str(@r[3], "g$i") };
law 'the same module can be imported again', (1 .. 3).list, -> $n { program('my module M~ { sub f~ is export { 5 } }; ' ~ 'import M~; ' x $n ~ 'f~()') == 5 && !(exception-of { EVAL 'use Test; ' x $n ~ '1' }).defined };

# Containers under the tags, and multis with protos in either place.
law 'a routine has one container under all its tags, and a tag does not know the routines of the others', @modules.head(15).List, -> $t, $ { my @known = known($t); my @ask = (^6).map(-> $i { my @own = tags-of($t[$i]); |@known.map(-> $k { ($k, $i, so $k eq any(@own)).item }) }).List;
    !@ask || do { my @r = program(source($t) ~ '; (' ~ @ask.map(-> ($k, $i, $there) { $there ?? "\&M~::EXPORT::{$k}::f{$i}~ =:= \&M~::EXPORT::ALL::f{$i}~" !! "!\&M~::EXPORT::{$k}::f{$i}~" }).join(', ') ~ ',)').list; ('the same container' => so(@ask.kv.map(-> $n, $q { $q[2] ?? @r[$n] !! True }).all), 'not there' => so(@ask.kv.map(-> $n, $q { $q[2] ?? True !! @r[$n] }).all)) } };
law 'candidates written before and after the import join those of the module, with a proto in it or not', (('', 'proto sub f~(Mu) is export {*};') X (('proto sub f~(Mu) {*}; multi sub f~(Str $x) { "Str $x" };', ''), ('', 'multi sub f~(Str $x) { "Str $x" };'), ('proto sub f~(Mu) {*};', 'multi sub f~(Str $x) { "Str $x" };')) X (0, 7)).List, -> ($in, $where, $i) { my ($before, $after) = $where.list;
    my @r = program("$before my module M~ \{ $in multi sub f~(Int \$x) is export \{ \"Int \$x\" \} \}; import M~; $after (f~($i), f~('a'))").list; same-str(@r[0], "Int $i") && same-str(@r[1], 'Str a') };

done-laws;
