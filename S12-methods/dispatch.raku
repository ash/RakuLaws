# Laws behind roast/S12-methods/calling_sets.t, defer-call.t, defer-next.t, lastcall.t, multi.t, default-trait.t,
# fallback.t, private.t, qualified.t, submethods.t and trusts.t
# Not covered: the nodal `$o.@candidates` forms with deferral in indirect_notation.t.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @ints   = flat small-ints(:max(10)), ints(:n(40));
my @values = flat @ints, strings(:n(40)), small-rats(:n(20)), True, 2.5e0;

# Generated chains of classes. Level 0 is the oldest; each level has the method or not, and defers in one way.
my @ways  = <none same with-more next next-with twice>;
my @plans = (^60).map(-> $ { my $n = 2 + rnd(4); my @l = (^$n).map({ rnd(4) ?? one-of(@ways) !! 'absent' }); @l[0] = 'none' if rnd(2); @l.List }).List;
my $serial = 0;
sub chain(@plan) {
    my $id = ++$serial; my @source;
    for @plan.kv -> $i, $way {
        my $body = do given $way {
            when 'absent'    { '' }
            when 'none'      { "\"{$i}(\$x)\"" }
            when 'same'      { "\"{$i}(\$x) \" ~ (callsame() // '-')" }
            when 'with-more' { "\"{$i}(\$x) \" ~ (callwith(\$x + 1) // '-')" }
            when 'next'      { "nextsame; 'never'" }
            when 'next-with' { "nextwith(\$x + 10); 'never'" }
            when 'twice'     { "my &up = nextcallee; \&up.defined ?? \"{$i}(\$x) [\" ~ \&up(self, \$x) ~ '|' ~ \&up(self, \$x + 1) ~ ']' !! '{$i}(' ~ \$x ~ ') -'" }
        };
        @source.push: "my class K{$id}n$i" ~ ($i ?? " is K{$id}n{$i - 1}" !! '') ~ ' { ' ~ ($way eq 'absent' ?? '' !! "method m(\$x) \{ $body \}") ~ ' }';
    }
    EVAL @source.join("\n") ~ "\nK{$id}n{@plan.end}"
}
# What the call should give, worked out without any dispatch.
sub model(@plan, Int $from, $x) {
    my $i = (0 .. $from).reverse.first({ @plan[$_] ne 'absent' });
    return Nil without $i;
    given @plan[$i] {
        when 'none'      { "{$i}($x)" }
        when 'same'      { "{$i}($x) " ~ (model(@plan, $i - 1, $x) // '-') }
        when 'with-more' { "{$i}($x) " ~ (model(@plan, $i - 1, $x + 1) // '-') }
        when 'next'      { model(@plan, $i - 1, $x) }
        when 'next-with' { model(@plan, $i - 1, $x + 10) }
        when 'twice'     { my $a = model(@plan, $i - 1, $x); $i == 0 || !@plan[^$i].grep(* ne 'absent') ?? "{$i}($x) -" !! "{$i}($x) [" ~ ($a // '') ~ '|' ~ (model(@plan, $i - 1, $x + 1) // '') ~ ']' }
    }
}
law 'callsame, callwith, nextsame, nextwith and nextcallee against a model of the chain', (('twice', 'absent'), |@plans.grep({ .grep(* ne 'absent') && !(.grep('twice') && .grep('next' | 'next-with')) })).List, -> $p { my $c = chain($p); my $want = model($p, $p.end, 5); my $got = $c.new.m(5); $want.defined ?? same-str($got // 'undefined', $want) !! !$got.defined };

class Top { has @.log is rw; method m($x) { @!log.push("Top $x"); "T$x" }; multi method n(Int $x) { "TopInt $x" }; multi method n($x) { "TopAny $x" } }
class Middle is Top { method m($x) { @.log.push("Middle $x"); my $r = callsame; @.log.push('back'); "M$r" }; multi method n(Int $x) { "MiddleInt " ~ callsame } }
class Bottom is Middle { method m($x) { @.log.push("Bottom $x"); nextwith($x * 2); @.log.push('never') } }
law 'callsame comes back, nextwith does not',      @ints, -> $x { my $o = Bottom.new; my $r = $o.m($x); same-str($r, "MT{$x * 2}") && alike($o.log.List, ("Bottom $x", "Middle {$x * 2}", "Top {$x * 2}", 'back')) };
law 'deferring in a multi goes on to the next candidate that takes the arguments', @values, -> $x { same-str(Middle.n($x), $x ~~ Int ?? "MiddleInt TopInt $x" !! "TopAny $x") };
law 'deferring with nowhere to go gives Nil',      @values, -> $x { my $after = 0; my class D { method cs($a) { my \r = callsame; $after++; r }; method cw($a) { my \r = callwith(42); $after++; r }; method ns($a) { nextsame; $after = 99 }; method nw($a) { nextwith(1); $after = 99 }; method ns2($a) { my \r = nextsame(); $after = 99; r }; method nw2($a) { my \r = nextwith(42); $after = 99; r } }; D.ns2($x) === Nil && D.nw2($x) === Nil && D.cs($x) === Nil && D.cw($x) === Nil && D.ns($x) === Nil && D.nw($x) === Nil && equal($after, 2) };
law 'lastcall ends the chain',                     @values, -> $x { my class P { method m($v) { "P$v" }; method c($v) { "P$v" } }; my class C is P { method m($v) { lastcall; nextsame }; method c($v) { lastcall; callsame() // 'none' } }; C.new.m($x) === Nil && same-str(C.new.c($x), 'none') };
law 'samewith starts the same method again with new arguments', (0 .. 25).list, -> $n { my class F { multi method fact(0) { 1 }; multi method fact(Int $k) { $k * samewith($k - 1) }; multi method str(Int $v) { samewith(~$v) }; multi method str(Str $v) { "<$v>" } }; equal(F.fact($n), [*] 1 .. $n) && same-str(F.str($n), "<$n>") };
law 'nextsame through candidates with a where, narrowest first', @ints, -> $x { my @seen; my class W { multi method m(Int $v where * > 0) { @seen.push('>0'); nextsame }; multi method m(Int $v where * < 10) { @seen.push('<10'); nextsame }; multi method m($v) { @seen.push('any'); $v } }; my $r = W.m($x); same($r, $x) && alike(@seen.List, (('>0' if $x > 0), ('<10' if $x < 10), 'any').List) };

# .? .+ .* against the candidates of each class.
class S1 { multi method f() { 's1' }; multi method f(Int $x) { 's1int' }; multi method f($x) { 's1any' }; method one { 1 } }
class S2 is S1 { multi method f() { 's2' }; multi method f(Int $x) { 's2int' } }
class S3 is S2 { }
law '.* and .+ call the one fitting candidate of each class, .? the first of all', pairs-of((S1, S2, S3), (flat @values, Nil)), -> \t, $x { my $o = t.new; my @int = $x ~~ Int ?? ('s1int',) !! ('s1any',); my @want = flat (t === S1 ?? () !! $x ~~ Int ?? 's2int' !! 's1any'), @int;
    ('.*' => alike($o.*f($x).List, @want.List), '.+' => alike($o.+f($x).List, @want.List), '.?' => same-str($o.?f($x), @want[0]), '.' => same-str($o.f($x), @want[0]), 'none' => alike($o.*f.List, t === S1 ?? ('s1',) !! ('s2', 's1'))) };
law 'a missing method: .? gives Nil, .* an empty list, .+ throws', (S1, S2, S3), -> \t { my $n = 'nosuch'; my $o = t.new; $o.?nosuch === Nil && alike($o.*nosuch, ()) && alike($o.*nosuch.List, ()) && throws-a({ $o.+nosuch }) && alike($o.*"$n"().List, ()) && throws-a({ $o.+"$n"() }) && throws-a({ $o."?one"() }, X::Method::NotFound) };
law 'the same with a name in a variable',          @values, -> $x { my $n = 'f'; my $o = S3.new; alike($o.*"$n"($x).List, $o.*f($x).List) && alike($o.+"$n"($x).List, $o.+f($x).List) && same-str($o.?"$n"($x), $o.f($x)) };

# Multi methods.
law 'a multi method is chosen by type, narrowest first, wherever it was declared', @values, -> $x { my class P { multi method g(Any $v) { 'Any' }; multi method g(Numeric $v) { 'Numeric' } }; my class C is P { multi method g(Int $v) { 'Int' }; multi method g(Bool $v) { 'Bool' }; multi method g(Str $v) { 'Str' } };
    my $want = $x ~~ Bool ?? 'Bool' !! $x ~~ Int ?? 'Int' !! $x ~~ Str ?? 'Str' !! 'Numeric'; same-str(C.g($x), $want) && same-str(P.g($x), $x ~~ Str ?? 'Any' !! 'Numeric') };
law 'multis by arity, by named argument and by value', @ints, -> $x { my class M { multi method h() { 0 }; multi method h($a) { 1 }; multi method h($a, $b) { 2 }; multi method h(:$k!) { "k$k" }; multi method v(0) { 'zero' }; multi method v($n) { $n } }; M.h == 0 && M.h($x) == 1 && M.h($x, $x) == 2 && M.h(k => $x) eq "k$x" && throws-a({ M.h(1, 2, 3) }, X::Multi::NoMatch) && (M.v($x) eq ($x == 0 ?? 'zero' !! $x)) };
law 'two equal candidates are ambiguous; is default decides', @ints, -> $x { my class T { multi method tie(Int $a) { 1 }; multi method tie(Int $b) { 2 }; multi method won(Int $a) { 2 * $a }; multi method won(Int $a) is default { 3 * $a } }; my class F is T { multi method tie(Int $c) { 3 }; multi method tie(Str $s) { 4 } }; throws-a({ T.tie($x) }, X::Multi::Ambiguous) && equal(T.won($x), 3 * $x) && equal(F.tie($x), 3) && equal(F.tie("$x"), 4) };
law 'two methods of one name that are not multi are an error', words-domain(:n(8)), -> $w { throws-a({ EVAL "my class C \{ method m-$w \{ \}; method m-$w\(\$x) \{ \} \}" }) && throws-a({ EVAL "my class C \{ method m-$w\() \{ \}; method m-$w\() \{ \} \}" }) };

# FALLBACK.
law 'FALLBACK gets the name and the arguments of every call nothing answers', (|(('wtf', 'bbq'), ('wtf', 'sausage')), |pairs-of(words-domain(:n(40)), @values)).List, -> $w, $x { my class F { method real { 'real' }; method FALLBACK($name, |c) { ($name, c) } }; my class K is F { }; my $n = "x-$w"; my ($name, $c) = F.new."$n"($x, k => $x).list; my $k = K."$n"();
    ('name' => same-str($name, $n), 'arguments' => $c[0] === $x && $c<k> === $x, 'inherited' => same-str($k[0], $n), 'real' => F.real eq 'real' && F.new.gist.defined, 'of Any' => F.new.^name eq 'F', 'on the type object, and inherited, with arguments' => do { my ($tn, $tc) = F."$n"($x, meat => $x).list; my ($kn, $kc) = K."$n"($x, meat => $x).list; same-str($tn, $n) && same-str($kn, $n) && $tc[0] === $x && $tc<meat> === $x && $kc[0] === $x && $kc<meat> === $x }) };
law 'a multi FALLBACK is chosen by name and by argument', words-domain(:n(60)), -> $w { my class F { multi method FALLBACK($n where /^ <[a..m]>/) { 'early' }; multi method FALLBACK($n) { 'late' }; multi method FALLBACK($n, Int $) { 'Int' }; multi method FALLBACK($n, Str $) { 'Str' } }; my $n = "{$w}-x"; same-str(F."$n"(), $w ~~ /^ <[a..m]>/ ?? 'early' !! 'late') && F."$n"(1) eq 'Int' && F."$n"('s') eq 'Str' && F."$n"('') eq 'Str' && F.new."$n"('') eq 'Str' && throws-a({ F."$n"(1.5) }) && do { my class G { multi method FALLBACK($n, Int $) { 'Int' }; multi method FALLBACK($n, Str $) { 'Str' } }; G."$n"(42) eq 'Int' && G.new."$n"('') eq 'Str' && throws-a({ G."$n"() }) } };

# Private methods.
class Priv { has $.v; method !p($x) { "$!v:$x" }; method pub($x) { self!p($x) }; method by-name($x) { my $n = 'p'; self!"$n"($x) }; method !where-from { 'Priv' }; method ask { self!where-from } }
class PrivKid is Priv { method !where-from { 'Kid' }; method kid { self!where-from } }
law 'a private method is called with !, also by name, and not from outside', (|((12, 24), (1, 12)), |pairs-of(@values, @values)).List, -> $a, $b { my $o = Priv.new(v => $a); same-str($o.pub($b), "$a:$b") && same-str($o.by-name($b), "$a:$b") && throws-a({ $o.p($b) }, X::Method::NotFound) && $o.?p($b) === Nil };
law 'private methods are not virtual',             [1], -> $ { PrivKid.new.ask eq 'Priv' && PrivKid.new.kid eq 'Kid' };
law 'a private method of a role acts in the class that does it', @values, -> $x { my role R { method !s { $x }; method !cls { ::?CLASS }; method r { self!s }; method c { self!cls } }; my class A does R { method own { self!s } }; my class B does R { }; same(A.own, $x) && same(A.r, $x) && A.c === A && B.c === B };

# Submethods.
law 'a submethod is not inherited, but can be called by its class', @values, -> $x { my class P { submethod s($v) { "P$v" }; method call($v) { self.s($v) } }; my class C is P { }; my class D is P { submethod s($v) { "D$v" } }; same-str(P.s($x), "P$x") && throws-a({ C.s($x) }, X::Method::NotFound) && same-str(C.new.P::s($x), "P$x") && same-str(D.s($x), "D$x") && same-str(D.new.call($x), "D$x") && throws-a({ C.new.call($x) }, X::Method::NotFound) };

# Qualified calls.
law 'a qualified call reaches a role or a parent and keeps self', @values, -> $x { my role R { method m { "R{self.v}" }; method me { self } }; my class P { has $.v; method m { "P{self.v}" }; method mine { self } }; my class C is P does R { method m { "C{self.v}" }; method me { self.R::me() }; method mine { self.P::mine() }; method all { (self.m, self.R::m, self.P::m, self.C::m) } }; my $o = C.new(v => $x); alike($o.all, ("C$x", "R$x", "P$x", "C$x")) && same-str($o.R::m, "R$x") && same-str($o.P::m, "P$x") && (-42).::Int::abs == 42 && $o.me === $o && $o.mine === $o };
law 'a method of the class hides the one of the role, callsame does not reach it', @values, -> $x { my role R { method m { 'R' } }; my class C does R { method m { 'C' ~ (callsame() // '-') } }; my class K is C { method m { 'K' ~ callsame } }; my class Pun is R { method m { 'P' ~ callsame } }; C.m eq 'C-' && K.m eq 'KC-' && Pun.m eq 'PR' };
law 'several roles mixed in later are all reached by name', @ints, -> $x { my role F1 { method f { 'F1' } }; my role F2 { method f { 'F2' } }; my class C { method f { 'C' } }; my $o = (C.new but F1) but F2; $o.f eq 'F2' && $o.F1::f eq 'F1' && $o.F2::f eq 'F2' && $o.C::f eq 'C' };
law 'calls of a mixin go to the mixin, then on with callsame', @values, -> $x { my class C { method f($v) { "C$v" } }; my role M { method f($v) { "M" ~ callsame } }; my role N { method f($v) { "N" ~ callsame } }; same-str((C.new but M).f($x), "MC$x") && same-str(((C.new but M) but N).f($x), "NMC$x") };

# Multis: which candidates are called, and when there is none.
class N1 { multi method f() { 'n1' }; multi method f(Int $x) { 'n1int' }; multi method f($x) { 'n1any' } }
class N2 is N1 { multi method f() { 'n2' }; multi method f(Int $x) { 'n2int' }; multi method f($x, $y, $z) { 'n2three' } }
law '.?, .* and .+ throw when the method is there but no candidate takes the arguments', ((1, 2), ('a', 'b'), (1, 2, 3, 4), (Mu,)), -> $args { my \o = N2.new; my \p = N1.new;
    ('.' => throws-a({ o.f(|$args) }, X::Multi::NoMatch), '.?' => throws-a({ o.?f(|$args) }, X::Multi::NoMatch), '.*' => throws-a({ o.*f(|$args) }, X::Multi::NoMatch), '.+' => throws-a({ o.+f(|$args) }, X::Multi::NoMatch), 'parent' => throws-a({ p.*f(|$args) }, X::Multi::NoMatch), 'not there' => o.?nosuch(|$args) === Nil && o.*nosuch(|$args).elems == 0) };
law '.* and .+ throw when one class of the chain has no candidate for the arguments', (1,), -> $ { my \o = N2.new; o.f(1, 2, 3) eq 'n2three' && throws-a({ o.*f(1, 2, 3) }, X::Multi::NoMatch) && throws-a({ o.+f(1, 2, 3) }, X::Multi::NoMatch) };
role RA { multi method mm { $.cnt += 1 }; multi method sm { $.cnt += 2 }; method plain { $.cnt += 5 } }
role RB { multi method mm { $.cnt += 3 } }
class CA does RA { has $.cnt is rw = 0 }
class CB is CA does RB { }
law '.?, .+ and .* find the methods that roles bring, once for each class', (('sm', 2, 2), ('plain', 5, 5), ('mm', 3, 4)), -> $t { my ($name, $first, $all) = $t.list; my @o = CB.new xx 4; @o = (^4).map({ CB.new }); @o[0]."$name"(); @o[1].?"$name"(); @o[2].+"$name"(); @o[3].*"$name"();
    ('.' => equal(@o[0].cnt, $first), '.?' => equal(@o[1].cnt, $first), '.+' => equal(@o[2].cnt, $all), '.*' => equal(@o[3].cnt, $all)) };
role RM1 { multi method k() { @.order.push('empty') }; multi method k(Str $a) { @.order.push('Str') } }
role RM2 { multi method k(Numeric $a) { @.order.push('Numeric') } }
law 'the multis of roles mixed in are one set: .* calls the fitting one once', flat(@ints[^12], 'text', 2.5, '', 1e0, Nil).List, -> $x { my class C { has @.order }; my $o = C.new; $o does (RM1, RM2); my $p = C.new; $p does (RM1, RM2); $o.*k($x) if $x.defined; $o.*k unless $x.defined; $p.k($x) if $x.defined;
    alike($o.order.List, (!$x.defined ?? 'empty' !! $x ~~ Str ?? 'Str' !! 'Numeric',)) && (!$x.defined || alike($p.order, $o.order)) };
law 'the candidates of a multi method are Methods, one for each declaration', (1 .. 6).list, -> $n { my @types = <Int Str Rat Num Bool Pair>; my \c = EVAL "my class C \{ {(^$n).map({ "multi method m({@types[$_]} \$x) \{ $_ \}" }).join('; ')} \}"; my $m = c.^methods(:local).first(*.name eq 'm'); my @c = $m.candidates;
    ('a Routine' => $m ~~ Routine, 'count' => equal(@c.elems, $n), 'Methods' => so(@c.all ~~ Method), 'in order' => alike(@c.map(*.signature.params[1].type.^name).List, @types[^$n].List)) };
law 'is default decides between two equal multi subs', @ints, -> $x { my multi tie(Int $a) { 2 * $a }; my multi tie(Int $b) is default { 3 * $b }; my multi none(Int $a) { 1 }; my multi none(Int $b) { 2 }; equal(tie($x), 3 * $x) && throws-a({ none($x) }, X::Multi::Ambiguous) };
law 'lastcall cuts the chain below, and what is above it goes on', @ints, -> $x { my class P { has @.log; multi method d($v) { @.log.push('parent') } }; my class C is P { multi method d($v) { @.log.push('any'); lastcall; callsame; @.log.push('any back') }; multi method d(Int $v) { @.log.push('int'); callsame; @.log.push('int back') } };
    my $o = C.new; $o.d($x); my $p = C.new; $p.d(~$x); alike($o.log.List, ('int', 'any', 'any back', 'int back')) && alike($p.log.List, ('any', 'any back')) };

# FALLBACK next to other ways to answer.
law 'a method, then handles *, then FALLBACK; CALL-ME answers ( )', (|(('in-the-madness', 'win!'), ('the-light', 'comes last'), ('spy', 'yes, I work')), |pairs-of(words-domain(:n(20)), @values)).List, -> $w, $x { my class D { method inner($v) { ('inner', $v) } }; my class C { has $!d handles * = D.new; method own($v) { ('own', $v) }; method FALLBACK($n, |c) { ($n, |c) }; method CALL-ME(|c) { ('called', |c) } }; my $o = C.new; my $n = "z-$w";
    ('own' => same-str($o.own($x)[0], 'own'), 'delegated' => same-str($o.inner($x)[0], 'inner') && same($o.inner($x)[1], $x), 'FALLBACK' => same-str($o."$n"($x)[0], $n) && same($o."$n"($x)[1], $x), '( )' => same-str($o($x)[0], 'called') && same($o($x)[1], $x)) };

# Names that only look like the other calls, and code that is called.
law '?, + or * at the start of a quoted name is part of the name', (<? + * ! .> X <own nosuch>).List, -> ($c, $n) { my class C { method own { 1 } }; my $name = $c ~ $n; throws-a({ C.new."$name"() }, X::Method::NotFound) && equal(C.new."own"(), 1) };
law 'a method with a type on its invocant takes only that type', @values, -> $x { my class C { method x(Int $a:) { $a + 1 } }; my $m = C.^lookup('x'); ('an object of the class' => throws-a({ C.new.x }, X::TypeCheck::Binding), 'as a sub' => $x ~~ Int ?? equal($m($x), $x + 1) !! throws-a({ $m($x) }, X::TypeCheck::Binding)) };
law 'assigning to $.b inside a method of a read-only attribute is refused', (|((Any, 1), (1, 42)), |pairs-of(@values, @values)).List, -> $a, $b { my class C { has $.b; method set($v) { $.b = $v } }; my $o = C.new(b => $a); throws-a({ $o.set($b) }) && same($o.b, $a) };
law '%_ in a method holds the named arguments, declared or not', (|(('x', 5), ('x', 42)), |pairs-of(words-domain(:n(30)), @values)).List, -> $k, $x { my class C { method implicit { %_ }; method declared(*%_) { %_ }; method passed { self.declared(|%_) }; method some(:$known) { %_ } }; my %a = $k => $x, other => 1;
    ('implicit' => alike(C.implicit(|%a).Hash, %a), 'declared' => alike(C.declared(|%a).Hash, %a), 'passed on' => alike(C.passed(|%a).Hash, %a), 'not the known' => alike(C.some(|%a, known => 2).Hash, %a)) };

# Roles with parameters, by their base name.
role Q[::T] { method of-type { "Q[{T.^name}]" } }
role Q { method of-type { 'Q' } }
role QQ does Q[Bool] { method inside { self.Q::of-type } }
class QI does Q[Int] { method of-type { 'class ' ~ self.Q::of-type } }
class QC is QI { method up { self.Q::of-type }; method of-type { 'child ' ~ callsame } }
class QP does Q { method of-type { 'class ' ~ self.Q::of-type } }
class QB does QQ { method of-type { 'class ' ~ self.Q::of-type } }
law 'a qualified call by the name of a role with parameters reaches the one that is done', (1,), -> $ {
    ('with a type' => same-str(QI.new.of-type, 'class Q[Int]'), 'without' => same-str(QP.new.of-type, 'class Q'), 'of the parent' => same-str(QC.new.up, 'Q[Int]') && same-str(QC.new.of-type, 'child class Q[Int]'), 'through another role' => same-str(QB.new.of-type, 'class Q[Bool]') && same-str(QB.new.inside, 'Q[Bool]')) };
role Bar::R[::T] { method of-type { T.^name }; method back { 'role ' ~ self.name } }
law 'the same for a role with a long name, and for a class the role calls back', (Int, Str, Rat, Array), -> \t { my \c = EVAL "my class C does Bar::R[{t.^name}] \{ method foo \{ self.Bar::R::of-type \}; method name \{ 'class' \}; method both \{ self.Bar::R::back \} \}"; same-str(c.new.foo, t.^name) && same-str(c.new.both, 'role class') };

# BUILD of a role mixed in, and submethods that the language itself asks.
law 'the BUILD of each role runs once, when it is mixed into the object', (1 .. 4).list, -> $n { my @ran; my role R1 { submethod BUILD { @ran.push('R1') } }; my role R2 { submethod BUILD { @ran.push('R2') } }; my class C { }; my @o = (^$n).map({ C.new }); my $before = @ran.elems; for @o { $_ does R1; $_ does R2 }
    ('not before' => equal($before, 0), 'each once' => alike(@ran.sort.List, (|('R1' xx $n), |('R2' xx $n)).List)) };
law 'a method or a submethod Bool decides the truth of its class and objects', (True, False), -> $b { my class M { method Bool { $b } }; my class S { submethod Bool { $b } }; my class MK is M { };
    ('method' => ((M || 42) === ($b ?? M !! 42)), 'submethod' => ((S || 42) === ($b ?? S !! 42)), 'instances' => ?M.new === $b && ?S.new === $b, 'inherited' => ?MK === $b) };
law 'a submethod Bool is not inherited',            (True, False), -> $b { my class S { submethod Bool { $b } }; my class K is S { }; ?K === False && ?K.new === True };

done-laws;
