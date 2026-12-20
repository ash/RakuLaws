# Laws behind the tests of roast/S14-roles/*.t that need language version 6.e: versioning.t, submethods-6e.t, attributes-6e.t and mixin-6e.t
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Hierarchies are lists of numbers: @roles[i] are the roles that role i does (all of them before it), @classes[i] those that
# class i does; class i is a child of class i - 1. With roles in it, the mro has after each class the roles it does, merged as
# C3 merges parents: those of a class from the last written to the first, those of a role from the first to the last.
sub merged(@lines) { my @s = @lines.map(*.Array).grep(+*); my @out;
    while @s { my $h = @s.map(*[0]).first(-> $c { !@s.first({ $c (elem) .skip }) }); return Nil without $h; @out.push($h); @s = @s.map({ [.grep(* != $h)] }).grep(+*) }
    @out.List }
sub role-line(@roles, $i) { my @below; for @roles[$i].list { my $l = role-line(@roles, $_); return Nil without $l; @below.push($l) }; my $m = merged(@below); $m.defined ?? ($i, |$m) !! Nil }
sub class-line(@roles, @does) { my @below; for @does.reverse { my $l = role-line(@roles, $_); return Nil without $l; @below.push($l) }; merged(@below) }
sub some-of($n, $one-in) { (^$n).grep({ rnd($one-in) == 0 }).List }
sub in-order($h) { my ($roles, $classes) = $h[0, 1]; so $classes.map({ class-line($roles, $_).defined }).all }
sub below($roles, $i) { ($i, |$roles[$i].map({ |below($roles, $_) })) }
sub twice($h) { my ($roles, $classes) = $h[0, 1]; $classes.first(-> $c { my @all = $c.map({ |below($roles, $_) }); +@all != +@all.unique }).defined }

# ---- submethods of roles ----

# One class and the roles it does: Roast's C1 does R0, C2 does R0 does R1 with R1 does R1a, and random ones.
my @one-class = (|((((),), ((0,),)), (((), (), (1,)), ((0, 2),)), (((), (0,), (0,), (1, 2)), ((3,),))), |(^12).map({ my $n = 1 + rnd(4); (((^$n).map({ some-of($_, 2) }).List), (some-of($n, 2) || (0,),).List) })).grep(&in-order).eager.List;
my $made = 0;
# The class, and a block that calls foo of one of the roles by its full name.
sub with-foo($h, $own) { my $roles = $h[0]; my $id = 'S' ~ $made++ ~ 'x'; my $c = "C$id";
    EVAL (|(^$roles).map(-> $i { "my role R$id$i " ~ $roles[$i].map({ "does R$id$_ " }).join ~ '{ submethod foo { "R' ~ $i ~ '" } }' }),
          "my class $c " ~ $h[1][0].map({ "does R$id$_ " }).join ~ ($own ?? '{ submethod foo { "own" } }' !! '{ }'), "($c, \{ " ~ (^$roles).map({ "$_ => -> \$o \{ \$o.R$id$_\::foo }" }).join(', ') ~ ' })').join(";\n") }
law 'a submethod of a role is not one of the class that does it', @one-class, -> $h { my \t = with-foo($h, False)[0]; my $e = exception-of({ t.new.foo });
    ('refused' => $e ~~ X::Method::NotFound, 'says' => $e.message.contains("No such method 'foo' for invocant of type '{t.^name}'"), 'as a fact' => !t.^submethod_table<foo>.defined) };
law 'a call with the name of the role finds it, through every role the class does', @one-class, -> $h { my ($c, $calls) = with-foo($h, False).list; my $o = $c.new; my @in = class-line($h[0], $h[1][0]);
    alike(@in.map({ $calls{$_}($o) }).List, @in.map({ "R$_" }).List) };
law 'a submethod of the class is called on it, and the ones of the roles by their full names still', @one-class, -> $h { my ($c, $calls) = with-foo($h, True).list; my $o = $c.new; my @in = class-line($h[0], $h[1][0]);
    ('own' => same-str($o.foo, 'own'), 'of the roles' => alike(@in.map({ $calls{$_}($o) }).List, @in.map({ "R$_" }).List)) };

# Every role does role 0, which has the attribute; each submethod gives its own name and the value.
my @round-one = @one-class.map(-> $h { my @r = $h[0].kv.map(-> $i, $d { $i ?? (|(0 unless 0 (elem) $d), |$d).List !! () }); ((@r.List, $h[1]).List) }).grep(&in-order).eager.List;
law 'WALK with :roles calls the submethods of the class and of all its roles, which share one attribute', (@round-one Z (-42, 'x', 7, |(^99))).list, -> ($h, $v) { my $roles = $h[0]; my $id = 'W' ~ $made++ ~ 'x';
    my \t = EVAL (|(^$roles).map(-> $i { "my role R$id$i " ~ $roles[$i].map({ "does R$id$_ " }).join ~ '{ ' ~ ($i ?? '' !! 'has $.foo; ') ~ 'submethod attr-val { $?ROLE.^name ~ ":" ~ ' ~ ($i ?? 'self.foo' !! '$!foo') ~ ' } }' }),
        "my class C$id " ~ $h[1][0].map({ "does R$id$_ " }).join ~ '{ submethod attr-val { $?CLASS.^name ~ ":" ~ self.foo } }', "C$id").join(";\n");
    alike(t.new(foo => $v).WALK('attr-val', :roles)().List, ("C$id:$v", |class-line($roles, $h[1][0]).map({ "R$id$_:$v" })).List) };

# ---- mixing in ----

my @ran; my class Empty-class { }
my role RB0 { submethod BUILD { @ran.push('B0') }; submethod TWEAK { @ran.push('T0') } }
my role RB1 { submethod BUILD { @ran.push('B1') }; submethod TWEAK { @ran.push('T1') } }
my role RB2 { submethod BUILD { @ran.push('B2') } }
my @builders = RB0, RB1, RB2;
law 'mixing in roles runs the BUILD and TWEAK of each once, and not before', ((0, 1), (1, 0), (0,), (2,), (0, 1, 2), (2, 1), (1, 2, 0)).list, -> @which { my @roles = @builders[@which]; my $written = '(' ~ @which.map({ "RB$_," }).join(' ') ~ ')'; my $want := @which.map({ |("B$_", ("T$_" if $_ < 2)) }).sort.List;
    @ran = (); my $o = Empty-class.new; my $before = +@ran; EVAL "\$o does $written"; my @does = @ran.sort; @ran = (); my $b = EVAL "Empty-class.new but $written"; my @but = @ran.sort;
    ('before' => $before == 0, 'does' => alike(@does.List, $want), 'but' => alike(@but.List, $want), 'does them' => so(@roles.map({ $o ~~ $_ && $b ~~ $_ }).all)) };
# A table: the forms of the trait "is built".
law 'a role with an attribute that "is built" can be mixed into a class and into an object', ('has $!foo is built(:bind)', 'has $!foo is built', 'has $.foo is built(False)', 'has $!foo is built(:bind) = 5', 'has @!foo is built(:bind)').list, -> $attr {
    ('a class' => !exception-of({ EVAL "class \{ } but role \{ $attr }" }).defined, 'an object' => !exception-of({ EVAL "class \{ }.new but role \{ $attr }" }).defined) };

# ---- versions ----
# Programs and modules of the language versions 6.c, 6.d and 6.e. The modules are written into a directory of our own; each
# program is a child process that prints one line "name: answer" for every question.
my $dir = $*TMPDIR.add("laws-six-e-S14-roles-$*PID"); $dir.mkdir; END { if $dir.e { .unlink for $dir.dir(test => { .ends-with('.raku') || .ends-with('.rakumod') }); clean($dir) } }
sub clean($d) { for $d.dir { .d ?? clean($_) !! .unlink }; $d.rmdir }
my %use = c => 'use v6.c;', d => 'use v6.d;', e => 'use v6.e.PREVIEW;';
my @rev = <c d e>;
sub answers($name, $program) { my $f = $dir.add("$name.raku"); $f.spurt($program); my $p = run($*EXECUTABLE, '-I', $dir.absolute, $f.absolute, :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    my %a; for $out.lines.grep(*.contains(': ')) { my ($k, $v) = .split(': ', 2); %a{$k} = $v }; %a{'(errors)'} = $err.lines.head(3).join(' | '); %a }
sub asked(%a, $k, $want) { %a{$k}:exists ?? same-str(%a{$k}, ~$want) !! Mismatch.new(got => "no answer: %a<(errors)>", want => ~$want) }
# Every module has one candidate of the role LawsVer, a class, an enum, a role with a submethod, and a role that logs its BUILD and TWEAK.
my %signature = c => '', d => '[::T]', e => '[::S, ::T]'; my %before = c => '', d => 'use LawsVerc;', e => 'use LawsVerd;'; my %puns = c => 'LawsVer', d => 'LawsVer[Str]', e => 'LawsVer[Str, Str]';
$dir.add("LawsVer$_.rakumod").spurt((%use{$_}, %before{$_}, 'role LawsVer' ~ %signature{$_} ~ ' is export { }', "class LawsClass$_ is export \{ }", "enum LawsEnum$_ is export <a$_ b$_ c$_>;",
    "role LawsSub$_ is export \{ submethod r6$_ \{ } }", "role LawsLog$_\[@stages] is export \{ submethod BUILD \{ @stages.push: '$_.BUILD' }; submethod TWEAK \{ @stages.push: '$_.TWEAK' } }").join("\n").subst(/ '}' $$/, '};', :g)) for @rev;
my @consumed = ('e',), ('c',), ('d',), ('c', 'e'), ('e', 'c'), ('d', 'e'), ('c', 'd', 'e');
my @logged   = ('e',), ('c',), ('d',), ('e', 'c'), ('e', 'd');
# A question is a name and an expression, which the child process puts through EVAL on its own.
sub asking($k, $code) { "say '$k: ', (try EVAL q«$code») // ('died: ' ~ (\$! // '').Str.lines.head);" }
my %asked = @rev.map(-> $main { $main => answers("roles-$main", (%use{$main}, 'use MONKEY-SEE-NO-EVAL;', |@rev.map({ "use LawsVer$_;" }),
    asking('role', 'my role Q0 { }; ~Q0.^candidates[0].^language-revision'), asking('pun', 'my role Q1 { }; ~Q1.new.^language-revision'), asking('class', 'my class Q2 { }; ~Q2.^language-revision'), asking('enum', 'my enum Q3 <q r>; ~Q3.^language-revision'),
    asking('pun of a role with a parameter', 'my role Q4 { }; my role Q4[::T] { has T $.attr }; ~Q4[Str].new.^language-revision'), asking('role of that pun', 'my role Q5 { }; my role Q5[::T] { has T $.attr }; ~Q5[Str].new.^roles[0].^language-revision'),
    asking('candidates', 'LawsVer.^candidates.map({ ~.^language-revision }).join(" ")'), |@rev.map({ |(asking("pun $_", '~' ~ %puns{$_} ~ '.new.^language-revision'), asking("class $_", "~LawsClass$_.^language-revision"), asking("enum $_", "~LawsEnum$_.^language-revision"), asking("role $_", "~LawsSub$_.^candidates[0].^language-revision")) }),
    |@consumed.kv.map(-> $i, @r { asking("submethods {@r}", "my class K$i " ~ @r.map({ "does LawsSub$_ " }).join ~ "\{ }; K{$i}.^language-revision ~ ' ' ~ K{$i}\.^submethod_table.keys.grep(/^r6/).sort.join(' ')") }),
    |(@logged X ('', 'own')).kv.map(-> $i, ($r, $own) { asking("stages $own {$r.list}", "my @st; my class L$i " ~ $r.map({ "does LawsLog$_\[@st] " }).join ~ ($own ?? '{ submethod BUILD { }; submethod TWEAK { } }' !! '{ }') ~ "; L$i.new; \@st.join(' ')") })).join("\n")) });
law 'a role, its pun, a class and an enum have the language revision of their program', (@rev X ('role', 'pun', 'class', 'enum', 'pun of a role with a parameter', 'role of that pun')).list, -> ($main, $what) { asked(%asked{$main}, $what, $main) };
law 'those of a module keep the revision of the module, whatever program uses them', (@rev X @rev X ('pun', 'class', 'enum', 'role')).list, -> ($main, $r, $what) { asked(%asked{$main}, "$what $r", $r) };
law 'the candidates of one role may come from modules of three versions', @rev, -> $main { asked(%asked{$main}, 'candidates', 'c d e') };
law 'a class gets the submethods of roles when both are older than 6.e, and never otherwise', (@rev X @consumed).list, -> ($main, @r) { asked(%asked{$main}, "submethods {@r}", "$main " ~ ($main eq 'e' ?? '' !! @r.grep(* ne 'e').map({ "r6$_" }).join(' '))) };
law 'BUILD and TWEAK of a role run beside those of the class when the role or the class is of 6.e, and else only where the class has none', (@rev X @logged X ('', 'own')).list, -> ($main, @r, $own) {
    my @run = @r.grep({ $_ eq 'e' || $main eq 'e' || !$own }); asked(%asked{$main}, "stages $own {@r}", (|@run.map({ "$_.BUILD" }), |@run.map({ "$_.TWEAK" })).join(' ')) };

done-laws;
