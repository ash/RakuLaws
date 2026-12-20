# Laws behind roast/S14-traits/routines.t, attributes.t and variables.t: traits declared in a block of their own, with the variables around them.
# (traits.raku declares its traits in the file, where a variable is the same while compiling and while running.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

law 'a wrapper put on by a trait in a block writes to the variable of that block', (0 .. 4).list, -> $n {
    my $got = do { my $recorder = ''; multi trait_mod:<is>(Routine $c, :$woowoo!) { $c.wrap: sub { $recorder ~= 'wrap' } }; sub foo is woowoo { }; foo for ^$n; $recorder }; same-str($got, 'wrap' x $n) };
law 'a trait that wraps with a multi of its own, without a proto', (1 .. 4).list, -> $n { my $ok = 0; { multi trait_mod:<is>(Routine $m, :$wraps-multi!) { multi y(|) { my $x = $m; 'wrapped' }; $m.wrap(&y) }; sub rt112664 is wraps-multi { 'bare' }; for ^$n { $ok++ if rt112664() eq 'wrapped' } }; equal($ok, $n) };
law 'a role with an array mixed into a routine that is then wrapped', (0 .. 5).list, -> $n { my @called; { my role R { has @.s is rw }; multi trait_mod:<is>(Routine $r, :$listens!) { $r does R; sub h(|) { for $r.s { &^m() } }; $r.wrap(&h) }; sub b is listens { }; for ^$n -> $i { push &b.s, { @called.push($i) } }; b }; alike(@called.List, (^$n).List) };
law 'a method of the metaclass keeps its wrapper', (1 .. 3).list, -> $n { my @got = EVAL 'my @seen; multi sub trait_mod:<is>(Routine:D $r is raw, :$watched!) { $r.wrap: -> | { @seen.push(True); callsame } }; my class Foo { method ^foo(Mu) is watched { 42 } }; my @r = (Foo.^foo xx ' ~ $n ~ '); (@seen.elems, @seen[0], |@r)'; alike(@got.List, ($n, True, |(42 xx $n))) };
law 'wrapping a routine with two parameters at compile time', ((1, 2), (0, 'a')), -> $a, $b { { multi trait_mod:<is>(Routine $r, :$trait_that_wraps!) { $r.wrap(-> |c { 2 * callsame; }) }; sub wrappee($x, $y) is trait_that_wraps { 42 }; equal(wrappee($a, $b), 84) } };

# Attributes of a class and its parent, variables of each kind.
law 'a trait on attributes of a parent and a child, seen once each however many objects are made', (1 .. 3).list, -> $n { my @got = EVAL 'my @names; multi trait_mod:<is>(Attribute $a, :$noted!) { push @names, $a.name }; my class T1 { has $!a is noted }; my class T2 is T1 { has %!b is noted; has @!c is noted }; my @o = (T2.new xx ' ~ $n ~ '); (@o.map({ $_ ~~ T2 }).all.so, @names.sort.List)'; alike(@got.List, (True, ('$!a', '%!b', '@!c'))) };
law 'a role by name with an argument on the container of attributes', <barks tweet moooo>, -> $w { my @got = EVAL 'my role doc { has $.doc is rw }; multi trait_mod:<is>(Attribute $a, doc, $arg) { $a.container.VAR does doc($arg) }; my class T3 { has $.dog is doc("' ~ $w ~ '"); has @.birds is doc("' ~ $w ~ '"); has %.cows is doc("' ~ $w ~ '") }; my $x = T3.new; ($x ~~ T3, $x.dog.VAR.doc, $x.birds.doc, $x.cows.doc)'; alike(@got.List, (True, $w, $w, $w)) };
law 'a trait on variables, by name and by role',   <barks tweet moooo>, -> $w { my @got = EVAL 'my @names; multi trait_mod:<is>(Variable:D $v, :$noted!) { push @names, $v.VAR.name }; my role Doc[Str:D $doc] { has $.doc is rw = $doc }; multi trait_mod:<is>(Variable:D $v, Str:D :$doc!) { $v.var.VAR does Doc[$doc] }; my $a is noted; my %b is noted; my @c is noted; my $dog is doc("' ~ $w ~ '"); my @birds is doc("' ~ $w ~ '"); my %cows is doc("' ~ $w ~ '"); (@names.sort.List, $dog.VAR.doc, @birds.VAR.doc, %cows.VAR.doc)'; alike(@got.List, (('$a', '%b', '@c'), $w, $w, $w)) };

done-laws;
