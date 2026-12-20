# Laws behind roast/S32-encoding/registry.t: classes of one's own that do Encoding, with other names, with none, with a list of none.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

class Plain does Encoding { has $.called; method name() { $!called }; method encoder() { die 'none' }; method decoder() { die 'none' } }
class Named is Plain { has @.others; method alternative-names() { @!others } }
# The registry is asked for the type object in Roast; here each encoding is an object with a name of its own.
my $count = 0;
sub fresh() { "law-encoding-{ $count++ }-{ rnd(1000) }" }
my @plain = (^20).map({ Plain.new(called => fresh()) }).List;
my @named = (^20).map({ my $n = fresh(); Named.new(called => $n, others => (^rnd(4)).map({ "{$n}-also-$_" })) }).List;

law 'an encoding without alternative names is registered, gives Nil, and is found by its name', @plain, -> $e { my \answer = Encoding::Registry.register($e); answer === Nil && Encoding::Registry.find($e.name) === $e };
law 'one with other names is found by each of them, in any case', @named, -> $e { my \answer = Encoding::Registry.register($e); answer === Nil && so((|$e.others, $e.name).map({ Encoding::Registry.find($_) === $e && Encoding::Registry.find(.uc) === $e }).all) };
law 'a name that is taken is refused, and the first one stays', (@plain[0], @plain[1], @named[0]), -> $e { my $again = Plain.new(called => $e.name); my $x = exception-of({ Encoding::Registry.register($again) }); $x ~~ X::Encoding::AlreadyRegistered && same-str($x.name.fc, $e.name.fc) && Encoding::Registry.find($e.name) === $e };
law 'a type object can be registered too', ('only once',), -> $ { my $name = fresh(); my \t = Metamodel::ClassHOW.new_type(name => 'TypeObject'); t.^add_parent(Plain); t.^add_method('name', method () { $name }); t.^compose; my \answer = Encoding::Registry.register(t); answer === Nil && Encoding::Registry.find($name) =:= t };

done-laws;
