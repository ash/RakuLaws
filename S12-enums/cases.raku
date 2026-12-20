# Laws behind the single cases of roast/S12-enums: names and values that are unusual, programs with an enum in a place of its own, and members mixed into values
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub text($v) { $v ~~ Positional && $v !~~ Enumeration ?? $v.map({ text($_) }).join(' ') !! $v.defined ?? $v.gist !! $v.^name }
sub gives($name, @cases) { law $name, @cases, -> $program, $want { my $got = try { text(EVAL($program)) }; same-str($got // "died with {$!.^name}", $want) } }

gives 'enums with no members, with names of core types, of values that are strings or of one name', (('my enum Ea < >; Ea.enums.elems', '0'), ('my enum Eb (); Eb.enums.elems', '0'), ('enum Ec <Block>; subset Ed; Ec.enums.keys.join(",")', 'Block'), ('enum Ee <Code>; Ee.enums.keys.join(",")', 'Code'), ("enum Ef <Code> #123457\n; Ef.enums.keys.join", 'Code'), ('my enum Eg (a => <42>); a.Str', 'a'), ('my enum Eh (a => <42>); a.value + 1', '43'),
    ('my enum Ei < Z >; (Z, +Z, Ei::Z)', 'Z 0 Z'), ('my enum Ej << :isnt<isnt> :arent<arent> >>; my Ej $f = Ej::isnt; ($f, ~$f, $f === Ej::isnt)', 'isnt isnt True'), ('constant @stuff = <A B C>; my enum Ek (@stuff); (A, B, C, +A, +B, +C)', 'A B C 0 1 2'), ('my enum El <⬆️ ⬇️>; (El::<⬆️>.raku.EVAL === El::<⬆️>, El::<⬇️>.raku.EVAL === El::<⬇️>)', 'True True'));
gives 'the members of an enum that is anonymous, or made in an expression, are in scope', (('enum :: <un deux>; (+un, ~un, +deux)', '0 un 1'), ('anon enum <un deux>; (+un, ~un, +deux)', '0 un 1'), ('my %e = enum :: < foo bar baz >; (+%e<bar>, +baz, %e.elems)', '1 2 3'), ('enum <seul>; +seul', '0'), ('my %e = enum <foo>; (%e.keys.elems, %e<foo>)', '1 0'));
gives 'enums that go through a module, a coercion, a role or an augment', (('module Ma { enum EA is export <B C> }; import Ma; (B.value, C.value, C)', '0 1 C'), ('enum Mb is export <Xa Xb Xc>; (+Xa, +Xc)', '0 2'), ('my enum FF <zero one two three>; my enum GG <fee fie foo fum>; (FF(+GG(2)).raku, FF(+GG(2)) === two, GG(+FF(3)) === fum)', 'FF::two True True'), ('my enum FG <zero one two three>; my enum GH <fee fie foo fum>; my &b = { FG(GH(2)).raku }; &b.arity', '0'), ('my enum Mc <one>; my role R { has $.e = one }; (one =:= R.new.e) || (one === R.new.e)', 'True'),
    ('my enum Md <AA BB>; AA does role { method !privy { 44 }; method m() { self!privy } }; AA.m', '44'), ('use MONKEY-TYPING; augment class Mu { method law-f { "inMu" } }; augment class Bool { method law-f { "inBool" } }; (True.law-f, Bool::True.law-f, 1.law-f)', 'inBool inBool inMu'), ('my enum Me (:!Lies, :Truth); (True ~~ Me, Truth ~~ Me, Truth.value, Lies.value)', 'False True True False'));
done-laws;
