# Laws behind roast/S10-packages/basic.t, scope.t and joined-namespaces.t
# Not covered: what Roast tests by loading files: export.t, nested-use.t, precompilation.t, require-and-use.t, require-and-use--dead-file.t, use-with-class.t, and the `use` parts of basic.t, scope.t and joined-namespaces.t
# S02-packages/package-lookup.raku has the laws about the stash of a package.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @kinds = <package module class role grammar>;
my @parts = <Alpha Beta Gamma Delta>;
# A kind and a name of one to three parts. Each program is run in a scope of its own with `my`, so that no name outlives its law.
my @names = (|(('role', ('Gamma27',)),), |(^15).map({ (one-of(@kinds), (^(1 + rnd(3))).map({ one-of(@parts) ~ rnd(100) }).eager.List) })).List;
# The same package declared by its long name, and as blocks one inside another.
sub joined($kind, @n, $body = '', $scope = 'my')  { "$scope $kind {@n.join('::')} \{ $body \}" }
sub nested($kind, @n, $body = '') { my $src = "$kind @n[*-1] \{ $body \}"; $src = "module $_ \{ $src \}" for @n.head(@n - 1).reverse; $src = "my $src" ; $src }

law 'the name of a package is its long name, its gist the last part', @names, -> $kind, $n { my $long = $n.join('::'); my $p := EVAL(joined($kind, $n) ~ '; ' ~ $long);
    ('^name' => same-str($p.^name, $long), 'gist' => same-str($p.gist, "({$n[*-1]})"), 'WHO' => same-str($p.WHO.Str, $long) && same-str($p.WHO.gist, $long) && $p.WHO ~~ Stash, 'undefined' => !$p.defined) };
law 'packages one inside another have the name written with ::', @names, -> $kind, $n { my $long = $n.join('::'); my $p := EVAL(nested($kind, $n) ~ '; ' ~ $long); same-str($p.^name, $long) && same-str($p.gist, "({$n[*-1]})") };
law '$?PACKAGE is the package around it, and is the outer one again afterwards', @names.grep({ $_[0] ne 'role' }).List, -> $kind, $n { my $long = $n.join('::'); my ($in, $same, $after) = EVAL('my ($in, $obj); ' ~ joined($kind, $n, 'BEGIN { $in = $?PACKAGE.^name; $obj = $?PACKAGE }') ~ "; (\$in, \$obj === $long, \$?PACKAGE.^name)").list;
    ('inside' => same-str($in, $long), 'object' => $same, 'after' => same-str($after, $?PACKAGE.^name)) };
# (A role declaration gives its one candidate, not the group of roles of that name.)
law 'a declaration gives the type it declares', @names.grep({ $_[0] ne 'role' }).List, -> $kind, $n { EVAL("my \$p = ({joined($kind, $n)}); \$p === {$n.join('::')}") === True };
law 'subsets and enums take long names too', @names, -> $, $n { my $long = $n.join('::'); my $s := EVAL("my subset $long of Int; $long"); my $e := EVAL("my enum $long <one two>; $long"); same-str($s.^name, $long) && same-str($s.gist, "({$n[*-1]})") && same-str($e.^name, $long) };

# What is seen from outside.
my @subs = (|(<package module class grammar> X (142,)), |pairs-of(<package module class grammar>, (0 .. 99).list, :n(10))).List;
law 'an our sub is reached by the long name; a my sub is not, nor is a name never declared', @subs, -> $kind, $v {
    my $P = $kind.tc ~ $v;    # a name of its own in each program
    ('our' => equal(EVAL("my $kind {$P}A \{ our sub f \{ $v \} \}; {$P}A::f()"), $v), 'my' => throws-a({ EVAL("my $kind {$P}B \{ sub f \{ $v \} \}; {$P}B::f()") }), 'bare' => throws-a({ EVAL("my $kind {$P}C \{ our sub only-in-p \{ $v \} \}; only-in-p()") }), 'never' => throws-a({ EVAL("my $kind {$P}D \{ \}; {$P}D::f()") })) };
law 'a sub in a package sees the variables around the package, and may change them', @subs, -> $kind, $v { my ($seen, $changed) = EVAL("my \$x = $v; my $kind P \{ our sub get \{ \$x \}; our sub set \{ \$x = -1 \} \}; my \$a = P::get(); P::set(); (\$a, \$x)").list; equal($seen, $v) && equal($changed, -1) };
law 'one name in two packages is two things', @subs, -> $kind, $v { my ($a, $b, $same) = EVAL("my module One \{ our sub f \{ $v \}; our class T \{ \} \}; my module Two \{ our sub f \{ {$v + 1} \}; our class T \{ \} \}; (One::f(), Two::f(), One::T === Two::T)").list; equal($a, $v) && equal($b, $v + 1) && $same === False };
law 'a type in a package is used by its short name inside, its long name outside', <class role grammar>, -> $kind { EVAL("my module M \{ our $kind T \{ method m \{ 7 \} \}; our class C \{ has T \$.t; method ok \{ T.^name \} \} \}; M::C.ok") eq 'M::T' && EVAL("my module M \{ our role R \{ \}; our class C does R \{ \} \}; M::C ~~ M::R") };
law 'temp on a package variable puts the old value back', ints(:n(12)).head(12).List, -> $v { my ($in, $after) = EVAL("my module M \{ our \$s = $v \}; my \$in = do \{ temp \$M::s; ++\$M::s \}; (\$in, \$M::s)").list; equal($in, $v + 1) && equal($after, $v) };

# What is an error.
law 'a type cannot be used before it is declared, and the message names it', @kinds, -> $kind { my $e = exception-of { EVAL "my \$x = NotYet$kind; $kind NotYet$kind \{ \}" }; $e.defined && $e.message.contains("NotYet$kind") };
law 'a routine cannot be declared twice', (<package module class grammar> X <sub>).map(*.List).List.List, -> $kind, $what { throws-a({ EVAL "my $kind P \{ $what f \{ 1 \}; $what f \{ 2 \} \}" }, X::Redeclaration) };
law 'nor a method in a class, or a token in a grammar', (('class', 'method m { 1 }'), ('role', 'method m { 1 }'), ('grammar', 'token t { a }')), -> $kind, $decl { throws-a({ EVAL "my $kind P \{ $decl; $decl \}" }) };
law 'a method a package does not have is X::Method::NotFound', <package module class grammar>, -> $kind { my $e = exception-of { EVAL "my $kind P \{ \}; P.nothing-there" }; $e ~~ X::Method::NotFound && $e.method eq 'nothing-there' };
law 'a parent that does not exist is X::Inheritance::UnknownParent', <class grammar>, -> $kind { my $e = exception-of { EVAL "my $kind P is NoSuchParent \{ \}" }; $e ~~ X::Inheritance::UnknownParent && $e.parent eq 'NoSuchParent' && $e.child eq 'P' };
law 'a unit declaration inside a block comes too late', <module class grammar role>, -> $kind { throws-a({ EVAL "my module A \{ unit $kind B; 1 + 1 \}" }, X::UnitScope::TooLate) };
law 'a class may be declared over a package of the same name, and after its stub', (1 .. 6).list, -> $i { same-str(EVAL("my package Over$i \{ \}; my class Over$i \{ method m \{ $i \} \}; Over{$i}.m").Str, ~$i) && same-str(EVAL("my class St::Ub$i \{ ... \}; my class St::Ub$i \{ method m \{ $i \} \}; St::Ub{$i}.new.m").Str, ~$i) };

# Long names, and what stands inside a package. Every program has names of its own.
my @long = (@kinds X (2, 3)).map(-> ($kind, $n) { ($kind, (^$n).map({ <Outer Middle Inner>[$_] ~ $kind.tc ~ $n }).List) }).List;
law 'declaring A::B makes A a package too, with a gist and a .raku', @long, -> $kind, $n { my ($gist, $raku, $name, $inner) = EVAL("$kind {$n.join('::')} \{ \}; ($n[0].gist, $n[0].raku, $n[0].^name, {$n.join('::')}.raku)").list;
    ('gist' => same-str($gist, "($n[0])"), 'raku' => same-str($raku, $n[0]), 'name' => same-str($name, $n[0]), 'raku of the inner one' => same-str($inner, $n.join('::'))) };
law 'enums and subsets in a package of any kind are reached by the long name', (<package module class grammar> X (0, 1, 2)).List, -> ($kind, $i) { my $P = "Holds$kind$i"; my @r = EVAL("$kind $P \{ our enum E <aa bb cc>; our subset S of Int; \}; ({$P}::E::{<aa bb cc>[$i]}.Numeric, {$P}::{<aa bb cc>[$i]}.Numeric, {$P}::S.WHO.gist, {$P}::S.WHO.Str, {$P}::S.gist)").list;
    ('value' => equal(@r[0], $i) && equal(@r[1], $i), 'WHO' => same-str(@r[2], "{$P}::S") && same-str(@r[3], "{$P}::S"), 'gist' => same-str(@r[4], '(S)')) };
law 'a class in a package can do a role of it by the long name of the role', <package module class grammar>, -> $kind { my $P = "Does$kind"; my @r = EVAL("$kind $P \{ role B \{ method m \{ 'of B' \} \}; class C does {$P}::B \{ \} \}; ({$P}::C.m, {$P}::C ~~ {$P}::B)").list; same-str(@r[0], 'of B') && @r[1] === True };
law 'a sub is called by its short name inside its package', (|(<package module class grammar role> X (42,)), |pairs-of(<package module class grammar role>, (0 .. 99).list, :n(10))).List, -> $kind, $v { my $got; EVAL("my $kind P \{ sub foo() \{ return $v \}; BEGIN \$got = foo() \}"); equal($got, $v) };
law 'use works in a package of any kind, and brings its names only there', (@kinds X (False, True)).List, -> ($kind, $unit) { my $seen = False; my $name = "Uses$kind$unit"; my $got = exception-of({ EVAL($unit ?? "unit $kind $name;use Test; BEGIN \$seen = \&is-deeply.defined" !! "my $kind $name \{ use Test; BEGIN \$seen = \&is-deeply.defined \}") });
    ('lives' => !$got.defined, 'inside' => $seen === True, 'outside' => throws-a({ EVAL 'is-deeply(1, 1)' }, X::Undeclared::Symbols)) };
law 'a module or a package has no unknown parent either', <module package class grammar>, -> $kind { my $e = exception-of { EVAL "$kind Orphan$kind is not_there_$kind \{ \}" }; ('type' => $e ~~ X::Inheritance::UnknownParent, 'parent' => same-str($e.?parent // '', "not_there_$kind")) };
law 'the WHO of any type is a Stash',              (Int, Any, Mu, Dateish, Bool, UInt, Test::Laws, IO::Path), -> Mu \T { T.WHO ~~ Stash && same-str(T.WHO.WHAT.gist, '(Stash)') };
my $main = $?PACKAGE.^name;
law 'the main program is in GLOBAL, whatever was declared before', [1], -> $ { same-str($main, 'GLOBAL') };
law 'an exported sub is not seen until it is imported', <package module>, -> $kind { my &decl = { "my $kind Gives$kind$_ \{ sub given-$kind$_ is export \{ 42 \} \};" }; my $e = exception-of { EVAL decl('A') ~ " given-{$kind}A()" }; ('not yet' => $e ~~ X::Undeclared::Symbols, 'imported' => equal(EVAL(decl('B') ~ " import Gives{$kind}B; given-{$kind}B()"), 42)) };


# An object of a type in a package, and roles and classes that meet in one.
law 'an object has the WHO of its class, under the long name', @names.grep({ $_[0] ne 'role' }).List, -> $kind, $n { my $long = $n.join('::'); my $o := EVAL(joined('class', $n) ~ "; {$long}.new"); ('type' => $o.WHO ~~ Stash, 'string' => same-str(~$o.WHO, $long), 'gist' => same-str($o.WHO.gist, $long)) };
law 'a class and a role of one package need no long name inside it', <package module class grammar>, -> $kind { my $P = "Short$kind"; my @r = EVAL("$kind $P \{ role B \{ method m \{ 'hi' \} \}; class C does B \{ \}; class D \{ method baz \{ 'hi' \} \}; our \$forty_two = 42; \}; ({$P}::C.new.m, {$P}::C ~~ {$P}::B, {$P}::D.new.baz, \${$P}::forty_two)").list; ('role' => same-str(@r[0], 'hi'), 'does' => so(@r[1]), 'class' => same-str(@r[2], 'hi'), 'variable' => equal(@r[3], 42)) };

# Programs that live, and what they give.
law 'code that runs while a package is made, and a module used before its text', (('module MapA$ { our $r = (1, 2, 3).map({ $_ }).join }; $MapA$::r', '123'), ('package MapB$ { our @a = map { $_ }, (1, 2, 3) }; @MapB$::a.join', '123'), ('module MapC$ { our $r = (1, 2, 3).map: { $_ * 2 }; our sub s { $r.join } }; MapC$::s()', '246'),
    ('my $got = Later$::bar(); module Later$ { our $x = 42; our sub bar() { $x.defined } }; $got', 'False'), ('module Now$ { our $x = 42; our sub bar() { $x.defined } }; Now$::bar()', 'True'), ('my @z; my $x = *²; for $x(42), $x(50) { push @z, $_ }; @z.join(" ")', '1764 2500')).kv.map(-> $i, ($p, $w) { ($p.subst('$ ', "$i ", :g).subst('$::', "$i\::", :g), $w) }).List, -> $program, $want { same-str(~EVAL($program), $want) };
law 'a name that stands for nothing is an error that says the name', ('Xa::Yb', 'Xa::Yb.new', 'Xa::Yb::f()', 'my Xa::Yb $x', 'NoXa'), -> $program { my $e = exception-of { my $r = EVAL $program; $r.sink }; ('error' => $e.defined, 'name' => $e.defined && $e.message.contains(/ 'Yb' | 'Xa' /)) };
law '::P for a package that is not there does not stop the program in an odd way', <P Q::R>, -> $n { my $e = exception-of { my $x = EVAL "my \$x = ::$n"; $x.defined }; !$e.defined || $e.message.contains($n) };
law 'a package with a semicolon and no unit is refused', <package module class grammar role>, -> $kind { throws-a({ EVAL "$kind PerlCode;\n'this is Perl code'" }) };

# Names, scopes and declarations of every kind; each program has names of its own.
my $own = 0;
sub fresh($source) { my $n = ++$own; EVAL $source.subst('§', "x$n", :g) }
my @outer = <package module class grammar>;
my %type = class => ('class T { method v { V } }', '.v'), role => ('role T { method v { V } }', '.new.v'), enum => ('enum T (one => V)', '.enums<one>'), module => ('module T { our sub v { V } }', '::v()');
law 'one name in two packages may be two kinds of type, each with its own value, its own name and a short gist', (%type.keys.sort X %type.keys.sort).kv.map(-> $i, $p { (@outer[$i % 4], |$p).item }).List, -> ($kind, $a, $b) { my ($one, $two, $ga, $gb, $name) = fresh("\{ $kind A§ \{ {%type{$a}[0].subst('V', 1)} \}; $kind B§ \{ {%type{$b}[0].subst('V', 2)} \}; (A§::T{%type{$a}[1]}, B§::T{%type{$b}[1]}, A§::T.gist, B§::T.gist, A§::T.^name) \}").list; ('values' => equal($one, 1) && equal($two, 2), 'gist' => $ga eq '(T)' && $gb eq '(T)', 'name' => $a eq 'enum' || so($name ~~ /^ A \w+ '::T' $/)) };
law 'the body of a package sees a my and an our variable around it and changes it, and so do its subs', (@outer X <my our>).kv.map(-> $i, $p { (|$p, (17, 19, 3)[$i % 3]).item }).List, -> ($kind, $scope, $x) { my @r = fresh("$scope \$v§ = $x; my \$seen; my $kind P§ \{ \$seen = \$v§; \$v§ = {$x + 1}; our sub get \{ \$v§ \}; our sub set(\$n) \{ \$v§ = \$n \} \}; my \$got = P§::get(); P§::set({$x + 2}); (\$seen, \$got, \$v§)").list;
    ('body sees' => equal(@r[0], $x), 'body changes' => equal(@r[1], $x + 1), 'sub changes' => equal(@r[2], $x + 2)) };
law 'a class may be declared over a package of its name, in every scope', ('', 'my ', 'our '), -> $scope { my ($name, $m, $o) = fresh("{$scope}package Over§ \{ \}; {$scope}class Over§ \{ has \$.a; method m \{ 'm' \} \}; (Over§.^name, Over§.m, Over§.new(a => 5).a)").list; $name.starts-with('Overx') && same-str($m, 'm') && equal($o, 5) };
law 'package with a semicolon inside a block comes too late, with unit and without', (@outer X ('', 'unit ')).List, -> ($kind, $unit) { throws-a({ fresh("my $kind A§ \{ {$unit}package B§; 1 + 1 \}") }, X::UnitScope::TooLate) };
law 'the value of a declaration is what it declares, in every scope', (|(@outer X ('my ', 'our ') X ('D§',)), |(('', 'my ', 'our ') X ('D§::E', 'D§::E::F')).kv.map(-> $i, $p { (@outer[$i % 4], |$p) })).map(*.List.item).List, -> ($kind, $scope, $n) { my ($same, $name) = fresh("my \$p = {$scope}$kind $n \{ \}; (\$p === $n, \$p.^name)").list; $same === True && $name.starts-with('Dx') && $name.ends-with($n.substr(2)) };
law 'a class with a long name can be used between its stub and its body', (1, 2, 3), -> $n { my $name = ('S§', 'In', 'Deep').head($n).join('::'); my @r = fresh("my class $name \{ ... \}; my \$o = $name.new; class $name \{ method m \{ $n \} \}; (\$o.m, $name.new.m, \$o.^name)").list; equal(@r[0], $n) && equal(@r[1], $n) && @r[2].ends-with($name.substr(2)) };
law 'the package that a long name makes has no methods of its own, the type in it has', (<class module role grammar package> X ('foo',)).List, -> ($kind, $m) { my $e = exception-of { fresh("$kind Out§::In \{ \}; Out§.$m") }; $e ~~ X::Method::NotFound && $e.method eq $m && same-str(fresh("$kind Out§::In \{ \}; Out§::In.^name.comb(/ '::' .+ /).join"), '::In') };
law '$?PACKAGE in a sub is the package the sub is written in, wherever it is called', (@outer X <my our>).List, -> ($kind, $scope) { my @r = fresh("$scope $kind P§ \{ our sub pkg \{ \$?PACKAGE \}; our sub ns \{ \$?PACKAGE.^name \}; our $kind Q§ \{ our sub pkg \{ \$?PACKAGE \} \} \}; my $kind R§ \{ our sub ask \{ P§::pkg() \} \}; (P§::pkg() === P§, P§::ns() eq 'P§', P§::Q§::pkg() === P§::Q§, R§::ask() === P§)").list;
    ('object' => @r[0], 'name' => @r[1], 'nested' => @r[2], 'called from another package' => @r[3]) };

done-laws;
