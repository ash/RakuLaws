# More laws behind roast/S12-meta: classhow.t, grammarhow.t and primitives.t; EXPORTHOW (exporthow.t) is in cases.raku
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
law 'a type made at run time, kept in an attribute, can be composed later', words-domain(:n(10)), -> $n { my class Foo { has $.a = Metamodel::ClassHOW.new_type(name => $n); method comp { $!a.^compose } }; my $o = Foo.new; my $before = $o.a.^name; $o.comp; ('name' => same-str($before, $n) && same-str($o.a.^name, $n), 'object' => $o.a.new.defined && $o.a.new.WHAT =:= $o.a, 'gist' => $o.gist.contains($n)) };
law 'an attribute of a type made at run time may take its type from an accessor', (Int => 5, Str => 'x', Rat => 1.5).map({ (::(.key), .value) }).List, -> \t, $v { my class ASNType { has $.type is rw }; my $new := Metamodel::ClassHOW.new_type(name => "LDAP{t.^name}"); my $a = ASNType.new(type => t); $new.^add_attribute(Attribute.new(name => '$!protocol-op', type => $a.type, package => $new, :has_accessor)); $new.^compose;
    ('empty' => $new.new.protocol-op === t, 'value' => same($new.new(:protocol-op($v)).protocol-op, $v), 'another type' => throws-a({ $new.new(:protocol-op([1])) })) };
law 'a class made at run time, held in a variable, matches its objects', words-domain(:n(10)), -> $n { my $t = Metamodel::ClassHOW.new_type(name => $n); $t.^compose; $t.new ~~ $t && $t.new.WHAT ~~ $t && 5 !~~ $t && same-str($t.new.^name, $n) };

grammar Maker { token TOP { <bottom> }; token bottom { <?> } }
law 'a grammar built in an action, from a token that another action made, parses', <bar foo x1>, -> $word { my $found; my class Act { method TOP($/) { my $g := Metamodel::GrammarHOW.new_type(name => 'Bnf'); $g.^add_method('TOP', token { <foo> }); $g.^add_method('foo', $<bottom>.ast[0]); $g.^compose; { my $/; $found = $g.new.parse($word) } }; method bottom($/) { make [token { $word }] } };
    ('outer' => Maker.parse('', :actions(Act)).defined, 'inner' => same-str(~$found, $word) && same-str(~$found<foo>, $word)) };

# Metamodel::Primitives.
my ($checks, $finds) = 0, 0;
class UnionHOW { has @!types; has $.name; submethod BUILD(:@!types) { }; method new_type(*@types) { my $how = self.new(:@types); my $t = Metamodel::Primitives.create_type($how, 'Uninstantiable'); $t.^set_name(@types.map({ .^name }).join(' | ')); $t }; method set_name(Mu $, $!name) { }; method name(Mu $) { $!name };
    method compose(Mu $t) { Metamodel::Primitives.configure_type_checking($t, [|@!types, Any, Mu], :authoritative, :call_accepts); $t }; method type_check(Mu $, Mu \check) { ++$checks; for |@!types, Any, Mu { return True if check<> =:= $_<> }; return False }; method accepts_type(Mu $, Mu \check) { for @!types { return True if Metamodel::Primitives.is_type(check, $_) }; return False }; method find_method(Mu $, $n) { $finds++; Any.^find_method($n) } }
law 'a union type with a meta-object of its own takes the values of its types, once composed', ((Int, Rat), (Str, Int), (Rat, Str)), -> \a, \b { my $u = UnionHOW.new_type(a, b); my @in = (a, b).map(-> \t { t === Int ?? 420 !! t === Rat ?? 4.2 !! 'w' }); my \other = (Int, Rat, Str).first({ $_ !=== a && $_ !=== b });
    my $made = !$u.DEFINITE && $u.HOW ~~ UnionHOW && $u.REPR eq 'Uninstantiable' && $u.^name eq "{a.^name} | {b.^name}"; $checks = 0; $finds = 0; my $before = !(a ~~ $u) && !(b ~~ $u) && !(@in[0] ~~ $u); my $left = ?($u ~~ a); my $asked = $checks > 0 && $finds > 0;
    $u.^compose; $checks = 0; my $after = a ~~ $u && b ~~ $u && @in[0] ~~ $u && @in[1] ~~ $u; my $no = other !~~ $u && Date.new(2000, 1, 1) !~~ $u; my $still = ?($u ~~ a); ('made' => ?$made, 'before' => $before && $left, 'asked' => $asked, 'composed' => $after && $no && $still, 'without asking' => equal($checks, 0)) };
law 'an object can be blessed again into a mixin type', <to other>, -> $n { my class SomeHOW { has $.name; method find_method(|) { Mu.^find_method('CREATE') } }; my $from = Metamodel::Primitives.create_type(SomeHOW.new(name => 'from')); Metamodel::Primitives.compose_type($from, { attribute => [] }); my $to = Metamodel::Primitives.create_type(SomeHOW.new(name => $n), :mixin); Metamodel::Primitives.compose_type($to, { attribute => [] });
    my $o = $from.CREATE; my $was = $o.HOW.name; Metamodel::Primitives.rebless($o, $to); same-str($was, 'from') && same-str($o.HOW.name, $n) };

done-laws;
