# Laws behind roast/S04-exceptions/fail-6e.t: from language version 6.e on a Failure made without an exception takes the one in $!
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

class X::Insignificant is Exception { has $.msg = 'nothing serious'; method message { $!msg } }
class X::Other         is Exception { has $.msg = 'other';           method message { $!msg } }
# The exception as a name and a message, made in the predicate.
my @thrown = ((('X::Insignificant', 'X::Other', 'X::AdHoc') X ('nothing serious', 'ignorable', 'two words', '1', 'ß', "two\nlines")));
sub make($type, $msg) { $type eq 'X::AdHoc' ?? X::AdHoc.new(payload => $msg) !! ::($type).new(:$msg) }
# What the code gives, as the exception of the Failure; the Failure is marked as handled.
sub inside(\f) { my $x = f ~~ Failure ?? f.exception !! Nil; f.so if f ~~ Failure; $x }

sub new-after($x)       { try { $x.throw }; Failure.new }
sub fail-after($x)      { try { $x.throw }; fail }
sub new-after-two($x)   { try { X::Other.new(:msg<first>).throw }; try { $x.throw }; Failure.new }
sub fail-after-two($x)  { try { X::Other.new(:msg<first>).throw }; try { $x.throw }; fail }
sub fail-with($x, $y)   { try { $x.throw }; fail $y }
sub new-with($x, $y)    { try { $x.throw }; Failure.new($y) }

law 'Failure.new and fail without an argument take the exception that is in $!', @thrown, -> ($type, $msg) { my $x = make($type, $msg);
    my $new = inside(new-after($x)); my $fail = inside(fail-after($x));
    ('new' => $new.WHAT === $x.WHAT, 'message of new' => same-str($new.?message, $msg), 'fail' => $fail.WHAT === $x.WHAT, 'message of fail' => same-str($fail.?message, $msg)) };
law 'it is the last one that was thrown', @thrown, -> ($type, $msg) { my $x = make($type, $msg);
    ('new' => same-str(inside(new-after-two($x)).?message, $msg), 'fail' => same-str(inside(fail-after-two($x)).?message, $msg)) };
law 'an argument comes before $!', @thrown, -> ($type, $msg) { my $x = make($type, 'in $!'); my $y = make($type, $msg);
    ('new' => same-str(inside(new-with($x, $y)).?message, $msg), 'fail' => same-str(inside(fail-with($x, $y)).?message, $msg), 'a string' => same-str(inside(fail-with($x, $msg)).?message, $msg)) };

done-laws;
