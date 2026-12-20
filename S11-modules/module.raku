# Laws behind roast/S11-modules/module.t and module-file.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# Modules one inside another, one to four deep, each level with a name of one or two parts.
# The long names are all different: a package is declared once in a process.
# So are the parts of a name: a module of the name of the one around it has a law of its own.
my @nests = (^40).map({ (^(1 + rnd(4))).map({ my $one = one-of(<Foo Bar Baz>) ~ rnd(50); rnd(4) ?? $one !! "$one\::In" }).unique.eager.List.item }).unique(:as(*.join('::'))).List;

law '$?PACKAGE and $?MODULE, ::?PACKAGE and ::?MODULE all name the module around them', @nests, -> $n { my $src = ''; for $n.list.reverse { $src = 'module ' ~ $_ ~ ' { BEGIN { @seen.push(($?PACKAGE.^name, $?MODULE.^name, ::?PACKAGE.^name, ::?MODULE.^name)) }; ' ~ $src ~ ' }' }
    my @seen = EVAL('my @seen; my ' ~ $src ~ '; @seen').list; my @want = (1 .. $n.elems).map({ my $long = $n.head($_).join('::'); ($long, $long, $long, $long) }); alike(@seen.map(*.List).sort(*[0].chars).List, @want.List) };
law 'the BEGIN blocks of nested modules run in the order they are written, from the outside in', (1 .. 5).list, -> $n { my $src = ''; for (^$n).reverse { $src = "module N$_ \{ BEGIN \@order.push($_); $src \}" }; alike(EVAL('my @order; my ' ~ $src ~ '; @order.List'), (^$n).List) };
law 'a unit module gives the rest of the file its name', @nests, -> $n { my $long = $n.join('::'); my @got; EVAL("unit module Unit::$long; \@got = \$?PACKAGE.^name, \$?MODULE.^name, ::?PACKAGE.^name, ::?MODULE.^name"); alike(@got.List, ("Unit::$long" xx 4).List) };
law 'in a class, $?PACKAGE is the class and $?MODULE the module around it', @nests, -> $n { my $long = $n.join('::'); my $got = EVAL("my module $long \{ our class C \{ method m \{ (\$?PACKAGE.^name, \$?MODULE.^name, \$?CLASS.^name) \} \} \}; {$long}::C.m"); alike($got.List, ("{$long}::C", $long, "{$long}::C")) };
law 'a module may have the name of the module around it, and each knows its own', cross(('Qux', 'Qux::In'), (2, 3)), -> $name, $n { my $src = ''; $src = "module $name \{ BEGIN \{ \@seen.push(\$?PACKAGE.^name) \}; $src \}" for ^$n;
    alike(EVAL('my @seen; my ' ~ $src ~ '; @seen').sort(*.chars).List, (1 .. $n).map({ ($name xx $_).join('::') }).List) };

done-laws;
