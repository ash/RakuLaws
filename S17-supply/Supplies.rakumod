# What the S17 laws share: waiting for other threads and collecting what a Supply emits,
# without ever hanging.
unit module Supplies;
use Test::Laws;

# Everything the Supply emits until it is done. &feed runs after the Supply is tapped: that is
# where a live Supplier emits. Dies if the Supply quits, or is not done within five seconds.
sub emitted($supply, &feed = { ; }) is export {
    my @got;
    my $end = Promise.new;
    $supply.tap: { @got.push: $_ }, done => { $end.keep }, quit => { $end.break: $_ };
    feed();
    await Promise.anyof($end, Promise.in(5)) unless $end;
    die 'not done within five seconds' unless $end;
    $end.result;
    @got
}

# The result of code that may wait for other threads. Dies if it takes more than ten seconds.
sub in-time(&code) is export {
    my $p = start code();
    await Promise.anyof($p, Promise.in(10));
    die 'still running after ten seconds' unless $p;
    $p.result
}

# What &chain makes of the values when they come from a live Supplier.
sub emitted-live(@values, &chain) is export {
    my $source = Supplier.new;
    emitted chain($source.Supply), { $source.emit($_) for @values; $source.done }
}

# The combinator gives the wanted values both on an on-demand supply and on a live one.
# &as puts the values in a common form first, where a routine may return a List or an Array.
sub gives(@values, &chain, @want, :&as = { $_ }) is export {
    my @wanted = @want.map(&as);
    ('from-list' => comes-to({ emitted(chain(Supply.from-list(@values))).map(&as) }, @wanted),
     'live'      => comes-to({ emitted-live(@values, &chain).map(&as) }, @wanted))
}

# One part of a law: a death in it does not hide the other parts.
sub comes-to(&code, @want) {
    my @got = try code().eager;
    $! ?? Mismatch.new(got => $!.message, want => @want, how => 'died') !! alike(@got, @want)
}
