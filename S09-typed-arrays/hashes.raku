# Laws behind roast/S09-typed-arrays/hashes.t
# Not covered: .of of a hash declared with a key type only (todo for Rakudo); S09-hashes/objecthash.raku has the laws about key types
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @words = <a b c d e f>;
my @maps  = (^100).map({ (^rnd(7)).map(-> $ { my $k = one-of(@words); $k => rnd(40) }).List.item }).List;
my @wrong = ('x', 1.5, 2e0).List;

law 'with values of the right type, a typed hash is the plain hash', @maps, -> $m { my Int %t = $m.list; my %p = $m.list; %t<z> = 1; %p<z> = 1; %t{'a', 'b'} = 5, 6; %p{'a', 'b'} = 5, 6; %t<c>:delete; %p<c>:delete; %t<d>++; %p<d>++;
    alike(%t.Map, %p.Map) };
law 'of and keyof, however it was declared', [1], -> $ { my Int %h; my %g of Int; my %p; ('of' => %h.of === Int && %g.of === Int && %p.of === Mu, 'keyof' => %h.keyof.^name eq 'Str(Any)' && %p.keyof.^name eq 'Str(Any)', 'type' => %h ~~ Hash[Int] && %h ~~ Associative[Int]) };
law 'a value of another type is refused by every way in, and nothing is stored', @wrong, -> $x { my Int %h = a => 1;
    ('element' => throws-a({ %h<a> = $x }, X::TypeCheck), 'new key' => throws-a({ %h<n> = $x }, X::TypeCheck), 'slice' => throws-a({ %h{'p', 'q'} = $x, $x }, X::TypeCheck), 'bind' => throws-a({ %h<b> := $x }, X::TypeCheck), 'list' => throws-a({ my Int %g = a => $x }, X::TypeCheck),
     'kept' => %h<a> == 1, 'no new keys' => alike(%h.keys.List, ('a',)), 'another typed hash' => do { my Str %s = y => 'b'; throws-a({ my Int %i = %s }) }) };
law 'a typed value cannot be dug into: no path is made', @words, -> $k { my Int %h; my $e = exception-of { %h{$k}<t> = 3; 1 }; $e.defined && equal(%h.elems, 0) };
law 'a missing value is the type object, and ++ starts from 0', @maps, -> $m { my Int %h = $m.list; %h<z> === Int && !(%h<z>:exists) && do { %h<z>++; %h<z> === 1 } };
law 'assigned to a plain hash, the type is left behind; bound or cloned, it stays', @maps, -> $m { my Int %h = $m.list; my %a = %h; my %b := %h; my %c := %h.clone; my Int %t = %h;
    ('assigned' => %a.of === Mu && %a !~~ Hash[Int], 'bound' => %b ~~ Hash[Int] && %b =:= %h, 'clone' => %c ~~ Hash[Int], 'equal' => alike(%a.Map, %h.Map) && alike(%c.Map, %h.Map) && alike(%t.Map, %h.Map)) };
law 'antipairs turns pairs round; invert spreads lists first', @maps, -> $m { my Int %h = $m.list; my Any %l = $m.map({ .key => [.value, .value + 1] });
    ('antipairs' => alike(%h.antipairs.sort({ .value }).map({ .key => .value }).List, %h.sort(*.key).map({ .value => .key }).List), 'invert' => alike(%l.invert.map({ "{.key}{.value}" }).sort.List, %l.kv.map(-> $k, $v { |$v.map({ "$_$k" }) }).sort.List)) };

# A hash on both sides of its own assignment.
law 'h = h, g is g laid over h; h = g, h is h laid over g', pairs-of(@maps, @maps, :n(120)), -> $m, $n { my %h = $m.list; my %g = $n.list; my %x = $m.list; my %y = $m.list; %x = %x, %g; %y = %g, %y; my %hg = |$m.list, |$n.list; my %gh = |$n.list, |$m.list;
    ('h, g' => alike(%x.Map, %hg.Map), 'g, h' => alike(%y.Map, %gh.Map), 'h, h' => do { %h = %h, %h; alike(%h.Map, $m.Hash.Map) }, 'other unchanged' => alike(%g.Map, $n.Hash.Map)) };
law 'the assignment gives the hash itself', pairs-of(@maps, @maps, :n(40)), -> $m, $n { my %h = $m.list; my %g = $n.list; my $r := (%h = %h, %g); $r =:= %h || alike($r.Map, %h.Map) };

done-laws;
