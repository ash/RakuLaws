# Laws behind roast/S12-construction/roles-6e.t: from language version 6.e on BUILD, TWEAK and DESTROY of roles run beside those of the classes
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

# The third list says who has the submethods: the roles, then the classes. Roast's hierarchy is the first: C0 does R0, C1 does R1 does R2 is C0.
my @plain = (((), (0,), ()), ((0,), (1, 2)), (1, 1, 1, 1, 1)), (((),), ((0,),), (1, 1)), (((),), ((0,),), (1, 0)), (((), ()), ((0, 1),), (1, 1, 1)), (((), (0,)), ((1,), ()), (1, 1, 0, 1));
my @random = (^22).map({ my $n = 2 + rnd(3); my $k = 1 + rnd(3); my @r = (^$n).map({ some-of($_, 2) }); my @c = (^$k).map({ some-of($n, 2) }); (@r.List, @c.List, (^($n + $k)).map({ rnd(4) ?? 1 !! 0 }).List) }).grep(&in-order).eager.List;
my @once  = |@plain, |@random.grep({ !twice($_) });
my @again = (((), (0,), (0,), (1, 2)), ((3,),), (1, 1, 1, 1, 1)), |@random.grep(&twice);

my @log; my $made = 0;
sub submethods($name, $has) { $has ?? <BUILD TWEAK>.map(-> $m { 'submethod ' ~ $m ~ '(*%a) { @log.push: "' ~ $m ~ ' ' ~ $name ~ ' " ~ (%a<arg> // "-") }' }).join('; ') !! '' }
sub declared($h) { my ($roles, $classes, $has) = $h.list; my $id = 'H' ~ $made++ ~ 'x'; my $nr = +$roles;
    EVAL (|(^$nr).map(-> $i { "my role R$id$i " ~ $roles[$i].map({ "does R$id$_ " }).join ~ '{ ' ~ submethods("R$i", $has[$i]) ~ ' }' }),
          |(^$classes).map(-> $i { "my class C$id$i " ~ $classes[$i].map({ "does R$id$_ " }).join ~ ($i ?? "is C$id" ~ ($i - 1) !! '') ~ ' { ' ~ submethods("C$i", $has[$nr + $i]) ~ ' }' }), "C$id" ~ ($classes - 1)).join(";\n") }
# From the oldest class to the youngest: its roles, the ones done first, then the class itself.
sub expected($h, $what, $arg) { my ($roles, $classes, $has) = $h.list; my $nr = +$roles;
    (^$classes).map(-> $i { slip(|class-line($roles, $classes[$i]).reverse.grep({ $has[$_] }).map({ "$what R$_ $arg" }), |("$what C$i $arg" if $has[$nr + $i])) }).List }
sub of($what) { @log.grep(*.starts-with($what)).List }
sub in-turn($h, $arg) { my \t = declared($h); @log = (); t.new(:$arg); ('BUILD' => alike(of('BUILD'), expected($h, 'BUILD', $arg)), 'TWEAK' => alike(of('TWEAK'), expected($h, 'TWEAK', $arg))) }
law 'BUILD and TWEAK of roles and classes run from the oldest class on, its roles before it, each with the arguments of new', @once, -> $h { in-turn($h, 42) };
law 'a role that is reached by two ways runs once in each class, after the roles it does', @again, -> $h { in-turn($h, 13) };
law 'the order is that of .^mro(:roles), turned round', @once, -> $h { my \t = declared($h); @log = (); t.new; my $nr = +$h[0];
    alike(of('BUILD').map(*.words[1]).List, t.^mro(:roles).reverse.map(*.^name).grep(/x/).map({ .substr(0, 1) ~ .comb(/\d+/).tail }).grep({ $h[2][(.starts-with('C') ?? $nr !! 0) + .substr(1)] }).List) };
law 'BUILD of a class or role runs before its own TWEAK', @once, -> $h { @log = (); declared($h).new; my @l = @log; so of('TWEAK').map(-> $t { my $b = @l.first($t.subst('TWEAK', 'BUILD'), :k); $b.defined && $b < @l.first($t, :k) }).all };

# Only submethods of a role run by themselves: a method BUILD, TWEAK or DESTROY of a role is a method like any other.
law 'a method BUILD or TWEAK of a role does not run when the class has a submethod of that name', (1, 42, 'x').list, -> $v { my @seen;
    my role S0 { submethod BUILD(:$arg) { @seen.push("S0 $arg") }; submethod TWEAK { @seen.push('T0') } }; my role M0 { method BUILD { @seen.push('M0') }; method TWEAK { @seen.push('N0') } };
    my class C0 does S0 does M0 { submethod BUILD { @seen.push('C0') }; submethod TWEAK { @seen.push('D0') } };
    C0.new(arg => $v); alike(@seen.sort.List, ('C0', 'D0', "S0 $v", 'T0').sort.List) };

# DESTROY: objects are made until one is destroyed, for five seconds at most. Each object keeps its own order.
law 'DESTROY runs in the reverse order of BUILD, to the end, and a method DESTROY of a role does not run', [1], -> $ { my @done; my $lock = Lock.new; my $built = False;
    my role R0 { submethod DESTROY { self.reg('R0') } }; my role R0a { method DESTROY { self.reg('R0a') }; submethod BUILD { $built = True } };
    my class C0 does R0 does R0a { submethod DESTROY { self.reg('C0') } }; my role R1 does R0 { submethod DESTROY { self.reg('R1') } }; my role R2 { submethod DESTROY { self.reg('R2') } };
    my class C1 does R1 does R2 is C0 { has @.order; submethod DESTROY { self.reg('C1') }; method reg($n) { @!order.push($n); $lock.protect({ @done = @!order.List unless @done }) if @!order == 6 } };
    my $until = now + 5; until $lock.protect({ +@done }) || now > $until { C1.new for ^500 }
    ('the order' => alike($lock.protect({ @done.List }), <C1 R2 R1 R0 C0 R0>), 'BUILD of the role with the method ran' => $built) };

done-laws;
