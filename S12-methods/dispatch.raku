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
law 'callsame, callwith, nextsame, nextwith and nextcallee against a model of the chain', @plans.grep({ .grep(* ne 'absent') && !(.grep('twice') && .grep('next' | 'next-with')) }).list, -> $p { my $c = chain($p); my $want = model($p, $p.end, 5); my $got = $c.new.m(5); $want.defined ?? same-str($got // 'undefined', $want) !! !$got.defined };

class Top { has @.log is rw; method m($x) { @!log.push("Top $x"); "T$x" }; multi method n(Int $x) { "TopInt $x" }; multi method n($x) { "TopAny $x" } }
class Middle is Top { method m($x) { @.log.push("Middle $x"); my $r = callsame; @.log.push('back'); "M$r" }; multi method n(Int $x) { "MiddleInt " ~ callsame } }
class Bottom is Middle { method m($x) { @.log.push("Bottom $x"); nextwith($x * 2); @.log.push('never') } }
law 'callsame comes back, nextwith does not',      @ints, -> $x { my $o = Bottom.new; my $r = $o.m($x); same-str($r, "MT{$x * 2}") && alike($o.log.List, ("Bottom $x", "Middle {$x * 2}", "Top {$x * 2}", 'back')) };
law 'deferring in a multi goes on to the next candidate that takes the arguments', @values, -> $x { same-str(Middle.n($x), $x ~~ Int ?? "MiddleInt TopInt $x" !! "TopAny $x") };
law 'deferring with nowhere to go gives Nil',      @values, -> $x { my $after = 0; my class D { method cs($a) { my \r = callsame; $after++; r }; method cw($a) { my \r = callwith(42); $after++; r }; method ns($a) { nextsame; $after = 99 }; method nw($a) { nextwith(1); $after = 99 } }; D.cs($x) === Nil && D.cw($x) === Nil && D.ns($x) === Nil && D.nw($x) === Nil && equal($after, 2) };
law 'lastcall ends the chain',                     @values, -> $x { my class P { method m($v) { "P$v" }; method c($v) { "P$v" } }; my class C is P { method m($v) { lastcall; nextsame }; method c($v) { lastcall; callsame() // 'none' } }; C.new.m($x) === Nil && same-str(C.new.c($x), 'none') };
law 'samewith starts the same method again with new arguments', (0 .. 25).list, -> $n { my class F { multi method fact(0) { 1 }; multi method fact(Int $k) { $k * samewith($k - 1) }; multi method str(Int $v) { samewith(~$v) }; multi method str(Str $v) { "<$v>" } }; equal(F.fact($n), [*] 1 .. $n) && same-str(F.str($n), "<$n>") };
law 'nextsame through candidates with a where, narrowest first', @ints, -> $x { my @seen; my class W { multi method m(Int $v where * > 0) { @seen.push('>0'); nextsame }; multi method m(Int $v where * < 10) { @seen.push('<10'); nextsame }; multi method m($v) { @seen.push('any'); $v } }; my $r = W.m($x); same($r, $x) && alike(@seen.List, (('>0' if $x > 0), ('<10' if $x < 10), 'any').List) };

# .? .+ .* against the candidates of each class.
class S1 { multi method f() { 's1' }; multi method f(Int $x) { 's1int' }; multi method f($x) { 's1any' }; method one { 1 } }
class S2 is S1 { multi method f() { 's2' }; multi method f(Int $x) { 's2int' } }
class S3 is S2 { }
law '.* and .+ call the one fitting candidate of each class, .? the first of all', pairs-of((S1, S2, S3), (flat @values, Nil)), -> \t, $x { my $o = t.new; my @int = $x ~~ Int ?? ('s1int',) !! ('s1any',); my @want = flat (t === S1 ?? () !! $x ~~ Int ?? 's2int' !! 's1any'), @int;
    ('.*' => alike($o.*f($x).List, @want.List), '.+' => alike($o.+f($x).List, @want.List), '.?' => same-str($o.?f($x), @want[0]), '.' => same-str($o.f($x), @want[0]), 'none' => alike($o.*f.List, t === S1 ?? ('s1',) !! ('s2', 's1'))) };
law 'a missing method: .? gives Nil, .* an empty list, .+ throws', (S1, S2, S3), -> \t { my $n = 'nosuch'; my $o = t.new; $o.?nosuch === Nil && alike($o.*nosuch.List, ()) && throws-a({ $o.+nosuch }) && alike($o.*"$n"().List, ()) && throws-a({ $o.+"$n"() }) && throws-a({ $o."?one"() }, X::Method::NotFound) };
law 'the same with a name in a variable',          @values, -> $x { my $n = 'f'; my $o = S3.new; alike($o.*"$n"($x).List, $o.*f($x).List) && alike($o.+"$n"($x).List, $o.+f($x).List) && same-str($o.?"$n"($x), $o.f($x)) };

# Multi methods.
law 'a multi method is chosen by type, narrowest first, wherever it was declared', @values, -> $x { my class P { multi method g(Any $v) { 'Any' }; multi method g(Numeric $v) { 'Numeric' } }; my class C is P { multi method g(Int $v) { 'Int' }; multi method g(Bool $v) { 'Bool' }; multi method g(Str $v) { 'Str' } };
    my $want = $x ~~ Bool ?? 'Bool' !! $x ~~ Int ?? 'Int' !! $x ~~ Str ?? 'Str' !! 'Numeric'; same-str(C.g($x), $want) && same-str(P.g($x), $x ~~ Str ?? 'Any' !! 'Numeric') };
law 'multis by arity, by named argument and by value', @ints, -> $x { my class M { multi method h() { 0 }; multi method h($a) { 1 }; multi method h($a, $b) { 2 }; multi method h(:$k!) { "k$k" }; multi method v(0) { 'zero' }; multi method v($n) { $n } }; M.h == 0 && M.h($x) == 1 && M.h($x, $x) == 2 && M.h(k => $x) eq "k$x" && throws-a({ M.h(1, 2, 3) }, X::Multi::NoMatch) && (M.v($x) eq ($x == 0 ?? 'zero' !! $x)) };
law 'two equal candidates are ambiguous; is default decides', @ints, -> $x { my class T { multi method tie(Int $a) { 1 }; multi method tie(Int $b) { 2 }; multi method won(Int $a) { 2 * $a }; multi method won(Int $a) is default { 3 * $a } }; my class F is T { multi method tie(Int $c) { 3 } }; throws-a({ T.tie($x) }, X::Multi::Ambiguous) && equal(T.won($x), 3 * $x) && equal(F.tie($x), 3) };
law 'two methods of one name that are not multi are an error', words-domain(:n(8)), -> $w { throws-a({ EVAL "my class C \{ method m-$w \{ \}; method m-$w\(\$x) \{ \} \}" }) };

# FALLBACK.
law 'FALLBACK gets the name and the arguments of every call nothing answers', pairs-of(words-domain(:n(40)), @values), -> $w, $x { my class F { method real { 'real' }; method FALLBACK($name, |c) { ($name, c) } }; my class K is F { }; my $n = "x-$w"; my ($name, $c) = F.new."$n"($x, k => $x).list; my $k = K."$n"();
    ('name' => same-str($name, $n), 'arguments' => $c[0] === $x && $c<k> === $x, 'inherited' => same-str($k[0], $n), 'real' => F.real eq 'real' && F.new.gist.defined, 'of Any' => F.new.^name eq 'F') };
law 'a multi FALLBACK is chosen by name and by argument', words-domain(:n(60)), -> $w { my class F { multi method FALLBACK($n where /^ <[a..m]>/) { 'early' }; multi method FALLBACK($n) { 'late' }; multi method FALLBACK($n, Int $) { 'Int' }; multi method FALLBACK($n, Str $) { 'Str' } }; my $n = "{$w}-x"; same-str(F."$n"(), $w ~~ /^ <[a..m]>/ ?? 'early' !! 'late') && F."$n"(1) eq 'Int' && F."$n"('s') eq 'Str' && throws-a({ F."$n"(1.5) }) };

# Private methods.
class Priv { has $.v; method !p($x) { "$!v:$x" }; method pub($x) { self!p($x) }; method by-name($x) { my $n = 'p'; self!"$n"($x) }; method !where-from { 'Priv' }; method ask { self!where-from } }
class PrivKid is Priv { method !where-from { 'Kid' }; method kid { self!where-from } }
law 'a private method is called with !, also by name, and not from outside', pairs-of(@values, @values), -> $a, $b { my $o = Priv.new(v => $a); same-str($o.pub($b), "$a:$b") && same-str($o.by-name($b), "$a:$b") && throws-a({ $o.p($b) }, X::Method::NotFound) && $o.?p($b) === Nil };
law 'private methods are not virtual',             [1], -> $ { PrivKid.new.ask eq 'Priv' && PrivKid.new.kid eq 'Kid' };
law 'a private method of a role acts in the class that does it', @values, -> $x { my role R { method !s { $x }; method !cls { ::?CLASS }; method r { self!s }; method c { self!cls } }; my class A does R { method own { self!s } }; my class B does R { }; same(A.own, $x) && same(A.r, $x) && A.c === A && B.c === B };

# Submethods.
law 'a submethod is not inherited, but can be called by its class', @values, -> $x { my class P { submethod s($v) { "P$v" }; method call($v) { self.s($v) } }; my class C is P { }; my class D is P { submethod s($v) { "D$v" } }; same-str(P.s($x), "P$x") && throws-a({ C.s($x) }, X::Method::NotFound) && same-str(C.new.P::s($x), "P$x") && same-str(D.s($x), "D$x") && same-str(D.new.call($x), "D$x") && throws-a({ C.new.call($x) }, X::Method::NotFound) };

# Qualified calls.
law 'a qualified call reaches a role or a parent and keeps self', @values, -> $x { my role R { method m { "R{self.v}" } }; my class P { has $.v; method m { "P{self.v}" } }; my class C is P does R { method m { "C{self.v}" }; method all { (self.m, self.R::m, self.P::m, self.C::m) } }; my $o = C.new(v => $x); alike($o.all, ("C$x", "R$x", "P$x", "C$x")) && same-str($o.R::m, "R$x") && same-str($o.P::m, "P$x") && (-42).::Int::abs == 42 };
law 'a method of the class hides the one of the role, callsame does not reach it', @values, -> $x { my role R { method m { 'R' } }; my class C does R { method m { 'C' ~ (callsame() // '-') } }; my class K is C { method m { 'K' ~ callsame } }; my class Pun is R { method m { 'P' ~ callsame } }; C.m eq 'C-' && K.m eq 'KC-' && Pun.m eq 'PR' };
law 'several roles mixed in later are all reached by name', @ints, -> $x { my role F1 { method f { 'F1' } }; my role F2 { method f { 'F2' } }; my class C { method f { 'C' } }; my $o = (C.new but F1) but F2; $o.f eq 'F2' && $o.F1::f eq 'F1' && $o.F2::f eq 'F2' && $o.C::f eq 'C' };
law 'calls of a mixin go to the mixin, then on with callsame', @values, -> $x { my class C { method f($v) { "C$v" } }; my role M { method f($v) { "M" ~ callsame } }; my role N { method f($v) { "N" ~ callsame } }; same-str((C.new but M).f($x), "MC$x") && same-str(((C.new but M) but N).f($x), "NMC$x") };

done-laws;
