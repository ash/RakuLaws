# Laws behind roast/S03-operators/set_addition.t, set_difference.t, set_elem.t, set_equality.t, set_intersection.t, set_multiply.t, set_proper_subset.t, set_subset.t, set_symmetric_difference.t
# and set_union.t: operands that a set operator must refuse. What the operators give is in sets.raku and sets-typed.raku.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @combining = '(|)' => &infix:<(|)>, '∪' => &infix:<∪>, '(&)' => &infix:<(&)>, '∩' => &infix:<∩>, '(-)' => &infix:<(-)>, '∖' => &infix:<∖>, '(^)' => &infix:<(^)>, '⊖' => &infix:<⊖>,
    '(+)' => &infix:<(+)>, '⊎' => &infix:<⊎>, '(.)' => &infix:<(.)>, '⊍' => &infix:<⊍>;
my @asking = '(elem)' => &infix:<(elem)>, '∈' => &infix:<∈>, '∉' => &infix:<∉>, '(cont)' => &infix:<(cont)>, '∋' => &infix:<∋>, '∌' => &infix:<∌>, '(==)' => &infix:<(==)>, '≡' => &infix:<≡>, '≢' => &infix:<≢>,
    '(<=)' => &infix:«(<=)», '⊆' => &infix:<⊆>, '⊈' => &infix:<⊈>, '(>=)' => &infix:«(>=)», '⊇' => &infix:<⊇>, '⊉' => &infix:<⊉>, '(<)' => &infix:«(<)», '⊂' => &infix:<⊂>, '⊄' => &infix:<⊄>,
    '(>)' => &infix:«(>)», '⊃' => &infix:<⊃>, '⊅' => &infix:<⊅>;

law 'a Failure on either side of a set operator is thrown', (|@combining, |@asking).map({ (.key, .value) }).List, -> $name, &op {
    ('on the right' => throws-a({ op(1, Failure.new) }, Exception), 'on the left' => throws-a({ op(Failure.new, ^3) }, Exception), 'the one that was made' => same-str(exception-of({ op(1, Failure.new('set aside')) }).message, 'set aside')) };

law 'a Set, Bag or Mix cannot be combined with a list without an end', (@combining.map({ (.key, .value) }) X (Set, SetHash, Bag, BagHash, Mix, MixHash)).map(-> ($o, $t) { ($o[0], $o[1], $t) }).List, -> $name, &op, $type {
    ('an empty one' => throws-a({ op($type.new, ^Inf) }, X::Cannot::Lazy), 'one of three' => throws-a({ op($type.new(<a b c>), ^Inf) }, X::Cannot::Lazy)) };

done-laws;
