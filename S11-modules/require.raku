# Laws behind roast/S11-modules/require.t, runtime.t, import-tag.t and module-file.t: require, and modules that are a text
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-S11-require-$*PID");
my %files =
    'ElwInner.rakumod' => q[unit module ElwInner; sub foo is export(:DEFAULT) { 'Inner::foo' }; sub bar is export { 'Inner::bar' }; our sub oursub { 'Inner::oursub' }; sub priv { 1 }],
    'ElwClass.rakumod' => 'unit class ElwClass; method foo { $?PACKAGE.^name }; method v { 42 }',
    'Elw/Deep/Name.rakumod' => 'unit class Elw::Deep::Name; method who { "deep" }; our $var = 7; our sub s { 8 }',
    'ElwConst.rakumod' => 'unit module ElwConst; sub two is export(:tagged) { 2 }; sub one is export { 1 }; our $top is export = 11; constant three is export = 3;',
    'ElwAsk.rakumod' => 'unit module ElwAsk; our sub ask { my $m = "ElwInner"; require ::($m) <&bar>; bar() }; our sub both { require ElwClass; ::("ElwClass").v }',
    'ElwNoModule.rakumod' => 'sub bar() is export { "NoModule::bar" }; sub ElwPlain { 1 }',
    'ElwTwoClasses.rakumod' => 'class ElwOneClass { method test1 { "test1" } }; class ElwTwoClass { method test2 { "test2" } }',
    'ElwGlobOuter.rakumod' => 'class ElwGlobOuter { method load { require ElwGlobInner; so ::("ElwGlobInner") !~~ Failure } }', 'ElwGlobInner.rakumod' => 'class ElwGlobInner { }',
    'ElwSet.rakumod' => 'class ElwSet { constant X = set <x y> }', 'ElwCool/Utils.rakumod' => 'unit module ElwCool::Utils;', 'ElwCool/Beans.rakumod' => 'class ElwCool::Beans { }', 'ElwCool/Cat.rakumod' => 'class ElwCool::Cat { method meow { "meow" } }', 'ElwCool/Cat/Goes/Splat.rakumod' => 'class ElwCool::Cat::Goes::Splat { method meow { "splat" } }',
    'ElwKinds.rakumod' => 'role ElwR is export { }; class ElwC is export { }; our constant ElwN is export = 42; our $question is export = "The Ultimate Question"',
    'ElwBad.rakumod' => 'unit module ElwBad; sub { ;',
    'ElwDies.rakumod' => 'unit module ElwDies; die "on loading";',
    'ElwFile.rakumod' => 'unit module ElwFile; our sub place { $?FILE }; our sub base { $?FILE.IO.basename }; our sub line { $?LINE }';
for %files.kv -> $name, $text { my $f = $dir.add($name); $f.parent.mkdir; $f.spurt("$text\n") }

sub result($program) { my $r = try { my $v = EVAL("use lib '$dir'; $program"); $v ~~ Failure ?? $v.sink !! ~$v }; $r // 'dies' }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { same-str(result($program), $want) } }
my $file = $dir.add('ElwInner.rakumod').Str;

law 'require loads a module by its name, by a name made at run time, and by its file', ('ElwInner', '::("ElwInner")', '::("Elw" ~ "Inner")', '"ElwInner.rakumod"', "'$file'", "\"$file\"", "ElwInner:file('$file')", 'ElwInner:file("ElwInner.rakumod")').list, -> $what {
    ('our sub' => same-str(result("require $what; ::('&ElwInner::oursub')()"), 'Inner::oursub'), 'the list' => same-str(result("require $what <\&bar>; bar()"), 'Inner::bar'), 'two' => same-str(result("require $what <\&foo \&bar>; foo() ~ bar()"), 'Inner::fooInner::bar'),
     'nothing else' => same-str(result("require $what <\&foo>; ::('\&bar')()"), 'dies'), 'nothing at all' => same-str(result("require $what; ::('\&foo')()"), 'dies')) };
law 'a name that is not exported cannot be asked of require', <priv nosuch oursub>, -> $name { throws-a({ EVAL "use lib '$dir'; require ElwInner <\&$name>; 1" }, X::Import::MissingSymbols) };
law 'the missing names are in the exception', (<priv>, <priv nosuch>, <zork priv nosuch>), -> $names { my $e = exception-of { EVAL "use lib '$dir'; require ElwInner <\&foo {$names.map({ "\&$_" })}>; 1" }; $e ~~ X::Import::MissingSymbols && alike($e.missing.map(*.Str).sort.List, $names.map({ "\&$_" }).sort.List) && same-str(~$e.from, 'ElwInner') };
gives 'require gives the type it loaded, under any spelling', (('(require ElwClass).^name', 'ElwClass'), ('(require ::("ElwClass")).v', '42'), ('(require ::("Elw::Deep::Name")).who', 'deep'), ('(require Elw::Deep::Name).^name', 'Elw::Deep::Name'), ('my $c = (require ElwClass); $c.new.foo', 'ElwClass'), ('require Elw::Deep::Name; Elw::Deep::Name.who', 'deep'), ('require Elw::Deep::Name; ::("Elw::Deep::Name").new.defined', 'True'), ('require ElwClass; ElwClass.v', '42'));
gives 'a module can require when one of its subs runs, and its names stay inside', (('use ElwAsk; ElwAsk::ask()', 'Inner::bar'), ('use ElwAsk; ElwAsk::both()', '42'), ('use ElwAsk; ElwAsk::ask(); ::("&bar")()', 'dies'), ('use ElwAsk; ElwAsk::ask() ~ ElwAsk::ask()', 'Inner::barInner::bar'));
gives 'names that require brings are lexical', (('{ require ElwInner <&bar>; bar() }', 'Inner::bar'), ('{ require ElwInner <&bar> }; ::("&bar")()', 'dies'), ('sub f { require ElwInner <&foo>; foo() }; f() ~ f()', 'Inner::fooInner::foo'), ('require ElwConst <&one $top>; one() + $top', '12'), ('require ElwConst <three>; three', '3'));
law 'require of what is not there is X::CompUnit::UnsatisfiedDependency, also by a name made at run time', ('ElwNot::There', '::("ElwNotThere")', 'Elw::Deep', 'ElwInner::Not', 'elwinner::x'), -> $n { throws-a({ EVAL "use lib '$dir'; require $n; 1" }, X::CompUnit::UnsatisfiedDependency) };
law 'a try around a failed require leaves the program going', ('ElwNotThere', 'ElwDies', "'$dir/none.rakumod'"), -> $n { same-str(result("my \$ok = 'before'; try \{ require $n; \$ok = 'loaded' \}; \$ok"), 'before') };
law '$?FILE in a module is the file it is in, as a path that can be read', [1], -> $ { my $p = result('use ElwFile; ElwFile::place()'); ('base' => result('use ElwFile; ElwFile::base()').starts-with('ElwFile.rakumod'), 'absolute' => $p.subst(/' (ElwFile)' $/, '').IO.is-absolute, 'names it' => $p.contains('ElwFile.rakumod'), 'line' => same-str(result('use ElwFile; ElwFile::line()'), '1')) };

gives 'require of a string gives the string; of a package, the package, there from the compilation on', (('require "ElwInner.rakumod"', 'ElwInner.rakumod'), ('(require ElwInner).gist', '(ElwInner)'), ('my $r; BEGIN { try EVAL q[$r = ElwStub] }; require ElwStub; 1', 'dies'), ('my $res = (require ::("ElwInner")); $res ~~ ::("ElwInner")', 'True'), ('my $res = (require ElwCool::Utils); $res === ::("ElwCool::Utils")', 'True'));
gives 'the package that require loaded shows its exports and its our subs in its stash', (('require "ElwInner.rakumod"; ::("ElwInner").WHO<EXPORT>.WHO<DEFAULT>.WHO<&bar>()', 'Inner::bar'), ('require ElwInner; ::("ElwInner").WHO<&oursub>()', 'Inner::oursub'), ('my $n = "ElwInner.rakumod"; require $n <&bar>; bar()', 'Inner::bar'), ('require ElwInner; ::("ElwInner")::("&oursub")()', 'Inner::oursub'));
gives 'what a file exports outside any module can be asked of require', (('require ElwNoModule <&bar>; bar()', 'NoModule::bar'), ('require ElwNoModule <&bar>; $ = bar()', 'NoModule::bar'));
law 'the classes of a file come into the package that require names for it', [1], -> $ { my $f = $dir.add('ElwTwoClasses.rakumod').Str; same-str(result("require ElwStubPack:file('$f'); (ElwStubPack::.keys.grep(/Class/).sort, ElwStubPack::<ElwOneClass>.test1, ElwStubPack::<ElwTwoClass>.test2).join(' ')"), 'ElwOneClass ElwTwoClass test1 test2') };
gives 'a module that a method requires is not seen outside that method', (('require "ElwGlobOuter.rakumod"; ::("ElwGlobOuter").load', 'True'), ('require "ElwGlobOuter.rakumod"; ::("ElwGlobOuter").load; ::("ElwGlobInner") ~~ Failure', 'True'), ('require "ElwGlobOuter.rakumod"; ::("ElwGlobOuter") ~~ Failure', 'False'));
gives 'packages of one name at the top are merged when several files are required', (|(("<Utils Beans Cat>.map(\{ ElwCool::\{\$_\}:exists \}).all.so", 'True'), ('ElwCool::Cat.new.meow', 'meow'), ('ElwCool::Cat::Goes::Splat.new.meow', 'splat'), ('::("ElwCool::Cat").new.meow', 'meow')).map(-> ($p, $w) { ('require ElwCool::Utils; { require ElwCool::Beans; require ElwCool::Cat; require ElwCool::Cat::Goes::Splat; ' ~ $p ~ ' }', $w) }), ('GLOBAL::<$elwkept> = "still here"; require ElwCool::Utils; GLOBAL::<$elwkept>', 'still here'));
gives 'a class with a Set constant', (('require ::("ElwSet"); ::("ElwSet::X") eqv set(<x y>)', 'True'), ('use ElwSet; ElwSet::X.keys.sort.join', 'xy'));
law 'a role, a class, a constant and a variable come through require as what they are', ('ElwKinds', '("ElwKinds.rakumod")', '::("ElwKinds")').list, -> $what { my $load = "require $what <ElwR ElwC ElwN \$question>;";
    ('role' => same-str(result("$load ::('ElwR') ~~ ElwR and ElwR.HOW ~~ Metamodel::ParametricRoleGroupHOW and ElwR.VAR !~~ Scalar"), 'True'), 'class' => same-str(result("$load ::('ElwC') ~~ ElwC and ElwC.HOW ~~ Metamodel::ClassHOW and ElwC.VAR !~~ Scalar"), 'True'),
     'constant' => same-str(result("$load ElwN ~ (ElwN.VAR ~~ Int)"), '42True'), 'variable' => same-str(result("$load \$question ~ (\$question.VAR ~~ Scalar)"), 'The Ultimate QuestionTrue')) };
gives 'require runs at BEGIN too, and after a change of the directory', (('BEGIN require ElwInner; 1', '1'), ('BEGIN require ElwInner <&bar>; 1', '1'), ('indir($*TMPDIR, { require ElwClass; ElwClass.v })', '42'));

# A module can also be made of a text with EVAL.
law 'a module made by EVAL is there afterwards under its name', <EvalOne EvalTwo EvalThree>, -> $n { EVAL "module {$n}M \{ our sub s \{ '$n' \}; our \$v = '$n' \}"; same-str(::("\&{$n}M::s")(), $n) && same-str(::("\${$n}M::v"), $n) };

law 'a file that does not compile, or dies, is an error of use, need and require that try can catch', (<use need require> X <ElwBad ElwDies>).map(*.List).List, -> $how, $n { my $p = run $*EXECUTABLE, '-I', $dir.Str, '-e', "my \$r = try \{ EVAL '$how $n; 1' \}; say \$r // 'caught'", :out, :err; my $o = $p.out.slurp(:close); $p.err.slurp(:close); same-str($o, "caught\n") };

sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
clear($dir);
done-laws;
