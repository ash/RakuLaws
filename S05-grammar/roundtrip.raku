# Laws behind roast/S05-grammar/action-stubs.t, and grammars as a whole: a text is made from a value, and the
# grammar with its actions must give the value back.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Arithmetic, with the value worked out as the text is made.
my grammar Calc {
    rule  TOP    { <sum> }
    rule  sum    { [ <term> ]+ % [ $<op>=<[+-]> ] }
    rule  term   { [ <factor> ]+ % [ '*' ] }
    proto token factor {*}
    token factor:sym<number> { '-'? \d+ }
    rule  factor:sym<( )>    { '(' ~ ')' <sum> }
}
my class Calc-Actions {
    method TOP($/)  { make $<sum>.made }
    method sum($/)  { my $v = $<term>[0].made; for $<op>.list Z $<term>.skip -> ($op, $t) { $v = $op eq '+' ?? $v + $t.made !! $v - $t.made }; make $v }
    method term($/) { make [*] $<factor>.map(*.made) }
    method factor:sym<number>($/) { make +~$/ }
    method factor:sym<( )>($/)    { make $<sum>.made }
}
sub space { (' ', '', '', '  ')[rnd(4)] }
# A sum, a product or a factor as (text, value).
sub a-sum($d) {
    my ($text, $value) = a-term($d).list;
    for ^rnd(3) { my ($t, $v) = a-term($d).list; if rnd(2) { $text ~= space() ~ '+' ~ space() ~ $t; $value += $v } else { $text ~= space() ~ '-' ~ space() ~ $t; $value -= $v } }
    ($text, $value)
}
sub a-term($d) {
    my ($text, $value) = a-factor($d).list;
    for ^rnd(2) { my ($t, $v) = a-factor($d).list; $text ~= space() ~ '*' ~ space() ~ $t; $value *= $v }
    ($text, $value)
}
sub a-factor($d) {
    if $d && rnd(3) == 0 { my ($t, $v) = a-sum($d - 1).list; return ('(' ~ space() ~ $t ~ space() ~ ')', $v) }
    my $n = rnd(20) - 5; (~$n, $n)
}
my @sums = (^80).map({ a-sum(3) }).eager;
law 'actions compute the value of an expression', @sums, -> $text, $value { my $m = Calc.parse($text, :actions(Calc-Actions)); $m && equal($m.made, $value) };
law 'a grammar without actions accepts the same and makes nothing', @sums, -> $text, $value { my $m = Calc.parse($text); $m && !$m.made.defined && same-str(~$m, $text) };
law 'an object does as actions as well as its class', @sums.head(30).eager, -> $text, $value {
    my $actions = Calc-Actions.new; my $m = Calc.parse($text, :$actions);
    equal($m.made, $value) && $m.actions === $actions };

# Data written and read: lists, maps, strings and numbers.
my grammar Data {
    rule  TOP    { ^ <value> $ }
    proto token value {*}
    token value:sym<number> { '-'? \d+ [ '.' \d+ ]? }
    token value:sym<true>   { <sym> }
    token value:sym<false>  { <sym> }
    token value:sym<string> { <string> }
    rule  value:sym<list>   { '[' ~ ']' [ [ <value> ]* % [ ',' ] ] }
    rule  value:sym<map>    { '{' ~ '}' [ [ <pair> ]* % [ ',' ] ] }
    rule  pair   { <string> ':' <value> }
    token string { '"' ~ '"' [ <text> | <escape> ]* }
    token text   { <-["\\]>+ }
    token escape { '\\' <( . )> }
}
my class Data-Actions {
    method TOP($/)    { make $<value>.made }
    method value:sym<number>($/) { make $/.contains('.') ?? $/.Rat !! $/.Int }
    method value:sym<true>($/)   { make True }
    method value:sym<false>($/)  { make False }
    method value:sym<string>($/) { make $<string>.made }
    method value:sym<list>($/)   { make $<value>.map(*.made).Array }
    method value:sym<map>($/)    { make $<pair>.map(*.made).Hash }
    method pair($/)   { make $<string>.made => $<value>.made }
    method string($/) { make $/.caps.map({ .value.Str }).join }
}
my @strings = strings(:n(40), :max(6)).grep(*.chars < 30).eager;
sub a-value($d) {
    given rnd($d ?? 7 !! 4) {
        return rnd(2000) - 1000 if $_ == 0;
        return rnd(200) - 100 + (1 + rnd(7)) / 8 if $_ == 1;
        return rnd(2) == 1 if $_ == 2;
        return one-of(@strings) if $_ == 3;
    }
    return [ (^rnd(4)).map({ a-value($d - 1) }) ] if rnd(2);
    my %h; %h{one-of(@strings)} = a-value($d - 1) for ^rnd(4);
    $%h
}
sub written($v) {
    given $v {
        when Bool { .Str.lc }
        when Str  { '"' ~ .subst(/ <["\\]> /, { "\\$/" }, :g) ~ '"' }
        when Associative { '{ ' ~ .keys.sort.map(-> $k { written($k) ~ ' : ' ~ written($v{$k}) }).join(', ') ~ ' }' }
        when Positional  { '[' ~ .map({ written($_) }).join(',') ~ ']' }
        default { .Str }
    }
}
my @values = (|(^120).map({ a-value(3) }), [], $%(), '"', '\\', 'a"b\\c').eager;
law 'what was written is read back', @values, -> $v {
    my $m = Data.parse(written($v), :actions(Data-Actions));
    $m && alike($m.made, $v) };
law 'and not when the last character is missing', @values.grep(* ~~ Str | Positional | Associative).eager, -> $v { !Data.parse(written($v).chop) };

# The order in which actions are called.
my grammar Letters { token TOP { <a> <b>+ <c> }; token a { . }; token b { <[a..m]> }; token c { .* } }
my class Order { has @.seen; method TOP($/) { @!seen.push: 'TOP' }; method a($/) { @!seen.push: "a$/" }; method b($/) { @!seen.push: "b$/" }; method c($/) { @!seen.push: "c$/" } }
law 'an action is called when its rule has matched, the inner before the outer', (^60).map({ (^(1 + rnd(3))).map({ ('a' .. 'm')[rnd(13)] }).join }).eager, -> $s {
    my $actions = Order.new;
    Letters.parse("z{$s}xy", :$actions);
    alike($actions.seen.List, ('az', |$s.comb.map({ "b$_" }), 'cxy', 'TOP')) };
law 'a missing action is no error', ('zax', 'zmm'), -> $s { my class Only { method b($/) { make 1 } }; my $m = Letters.parse($s, :actions(Only)); $m && !$m.made.defined && equal($m<b>.map(*.made).sum, $m<b>.elems) };

done-laws;
