# Laws behind roast/S12-class/mro-6e.t: .^mro and .^mro_unhidden with roles in them, :roles and :concretizations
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

my @hierarchies = (|((((),), ((), (0,), ())), (((), (0,), (0,), (1, 2)), ((3,),))), |(^36).map({ my $n = 1 + rnd(4); my @r = (^$n).map({ some-of($_, 2) }); (@r.List, (^(1 + rnd(3))).map({ some-of($n, 2) }).List) })).grep(&in-order).eager.List;
my $made = 0;
sub declared($h, :$hides) { my ($roles, $classes) = $h.list; my $id = 'H' ~ $made++ ~ 'x';
    EVAL (|(^$roles).map(-> $i { "my role R$id$i " ~ $roles[$i].map({ "does R$id$_ " }).join ~ '{ }' }),
          |(^$classes).map(-> $i { "my class C$id$i " ~ $classes[$i].map({ "does R$id$_ " }).join ~ ($i ?? ($hides && $i == $classes - 1 ?? 'hides' !! 'is') ~ " C$id" ~ ($i - 1) !! '') ~ ' { }' }), "C$id" ~ ($classes - 1)).join(";\n") }
sub named(@t) { @t.map({ .^name.subst(/H\d+x/, '') }).List }
sub line-of($h, @which) { (|@which.map(-> $i { "C$i", |class-line($h[0], $h[1][$i]).map({ "R$_" }) }).flat, 'Any', 'Mu').List }
sub downwards($h) { (^$h[1]).reverse }
sub a-role(Mu \t) { t.HOW.archetypes.composable }

law '.^mro(:roles) has after each class the roles it does', @hierarchies, -> $h { alike(named(declared($h).^mro(:roles)), line-of($h, downwards($h))) };
law '.^mro(:concretizations) has the same, each the concrete role of the class before it', @hierarchies, -> $h { my \t = declared($h); my @c = t.^mro(:concretizations); my @r = t.^mro(:roles); my $last := t; my $wrong = 0;
    for ^@c -> $i { my $c := @c[$i]<>; if a-role($c) { $wrong++ unless $c.HOW.^name.contains('ConcreteRole') && $c =:= $last.^concretization(@r[$i]<>, :local) } else { $last := $c; $wrong++ unless $c =:= @r[$i]<> } }
    ('names' => alike(named(@c), line-of($h, downwards($h))), 'the same roles' => $wrong == 0) };
law 'without its roles it is .^mro', @hierarchies, -> $h { my \t = declared($h); my @r = t.^mro(:roles).grep({ !a-role($_) }); my @m = t.^mro; @r == @m && so (^@m).map({ @r[$_]<> =:= @m[$_]<> }).all };
law 'the class matches all that is in it', @hierarchies, -> $h { my \t = declared($h); alike(t.^mro(:roles).grep({ !(t ~~ $_) }).map(*.^name).List, ()) };
law 'where nothing is hidden .^mro_unhidden is .^mro', @hierarchies, -> $h { my \t = declared($h); alike(named(t.^mro_unhidden(:roles)), named(t.^mro(:roles))) };
law 'a class that hides its parent leaves it and its roles out of .^mro_unhidden, not out of .^mro', @hierarchies.grep({ .[1] > 1 }).list, -> $h { my \t = declared($h, :hides); my @all = downwards($h); my $some = line-of($h, @all.grep(* != $h[1] - 2));
    ('unhidden' => alike(named(t.^mro_unhidden(:roles)), $some), 'concrete' => alike(named(t.^mro_unhidden(:concretizations)), $some),
     'all' => alike(named(t.^mro(:roles)), line-of($h, @all)), 'plain' => alike(named(t.^mro_unhidden), $some.grep(!*.starts-with('R')).List)) };

# A table: Roast's hierarchies, with parents on roles, parameters and hiding. Each case makes its own classes and roles and
# says whether .^mro_unhidden is asked, and what comes before Any.
my @cases =
    ('roles',                            False, { my class C1 { }; my role R2a { }; my class C2 does R2a is C1 { }; my class C3 is C2 { }; (C3, (C3, C2, R2a, C1)) }),
    ('a role with a parameter',          False, { my class C1 { }; my role R2a { }; my role R2a[::T] { }; my class C2 does R2a[Int] is C1 { }; my class C3 is C2 { }; (C3, (C3, C2, R2a[Int], C1)) }),
    ('a parent on a role',               False, { my class C1 { }; my role R2a is C1 { }; my class C2 does R2a { }; my class C3 is C2 { }; (C3, (C3, C2, R2a, C1)) }),
    ('hiding a class hides its roles',   True,  { my class C1 { }; my role R2a is C1 { }; my class C2 does R2a { }; my class C3 hides C2 { }; (C3, (C3, C1)) }),
    ('.^mro does not look at hiding',    False, { my class C1 { }; my role R2a is C1 { }; my class C2 does R2a { }; my class C3 hides C2 { }; (C3, (C3, C2, R2a, C1)) }),
    ('a punned role that is hidden',     True,  { my class C1 { }; my class C2 is C1 { }; my role R3b is C2 { }; my role R3a is hidden does R3b { }; my class C3 is R3a { }; (C3, (C3, C2, C1)) }),
    ('the same with a parameter',        True,  { my class C1 { }; my class C2 is C1 { }; my role R3b is C2 { }; my role R3a is C2 { }; my role R3a[::T] is hidden does R3b { }; my class C3 is R3a[Str] { }; (C3, (C3, C2, C1)) }),
    ('hides on a role',                  True,  { my class C1 { }; my class C2 is C1 { }; my role R3b is C2 { }; my role R3a does R3b { }; my class C3 hides R3a { }; (C3, (C3, C2, C1)) }),
    ('hides on a role with a parameter', True,  { my class C1 { }; my class C2 is C1 { }; my role R3b is C2 { }; my role R3a { }; my role R3a[::T] does R3b { }; my class C3 hides R3a[Str] { }; (C3, (C3, C2, C1)) }),
    ('a role that hides a class',        True,  { my class C1 { }; my class C2 is C1 { }; my role R3b hides C2 { }; my role R3a does R3b { }; my class C3 does R3a { }; (C3, (C3, R3a, R3b, C1)) });
# How far the types are the wanted ones; a role with a parameter stands in the mro as the role it was made from.
sub same-so-far(@got, Mu \t, @want, $concrete) { my $last := t;
    for ^@want -> $i { my $e := @want[$i]<>; return $i unless t ~~ $e;
        if a-role($e) { $e := $concrete ?? $last.^concretization($e, :local) !! $e.HOW.^name.contains('CurriedRole') ?? $e.^curried_role !! $e } else { $last := $e }
        return $i unless @got[$i]<> =:= $e }
    +@want }
law 'parents on roles, parameters and hiding: the very types, in the order of the table', ((^@cases) X (False, True)).list, -> ($i, $concrete) { my ($what, $unhid, &make) = @cases[$i].list; my ($t, $want) = make().list; my %how = $concrete ?? :concretizations !! :roles;
    my @got = ($unhid ?? $t.^mro_unhidden(|%how) !! $t.^mro(|%how)).head(*-2); ('how many' => equal(+@got, +$want), 'types' => equal(same-so-far(@got, $t, $want, $concrete), +$want)) };

done-laws;
