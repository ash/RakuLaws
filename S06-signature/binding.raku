# Laws behind roast/S06-signature/arity.t, positional.t, optional.t, errors.t and slurpy-params.t: generated signatures against a model of binding
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# A signature: how many required and optional positionals, the slurpy array if any, what
# named parameters (:$r! required, :$d = 'dd' with a default, :$p plain), and a slurpy hash or not.
# Four that take no names at all come first, the first of them nothing at all.
my @shapes = |((0, 0, ''), (1, 0, ''), (0, 1, ''), (1, 0, '**@s')).map({ %( req => .[0], opt => .[1], slurpy => .[2], named => (), rest => False ) }), |(^67).map({ %( req => rnd(4), opt => rnd(3), slurpy => one-of(('', '', '*@s', '**@s', '+@s')),
    named => <r d p>.grep({ rnd(2) }).eager.List, rest => ?rnd(2) ) }).eager.List;
my %named-text = r => ':$r!', d => ":\$d = 'dd'", p => ':$p';

sub signature-text(%s) {
    (|(1 .. %s<req>).map({ "\$q$_" }), |(1 .. %s<opt>).map({ "\$o$_ = 'def$_'" }), |(%s<slurpy> || Empty),
     |%s<named>.map({ %named-text{$_} }), |(%s<rest> ?? '*%h' !! Empty)).join(', ')
}
sub compiled(%s) {
    my @parts = |(1 .. %s<req>).map({ "\$q$_" }), |(1 .. %s<opt>).map({ "\$o$_" }), |(%s<slurpy> ?? '"[" ~ @s.map(*.raku).join("; ") ~ "]"' !! Empty),
        |%s<named>.map({ "'$_=' ~ (\$$_ // 'undef')" }), |(%s<rest> ?? '"<" ~ %h.keys.sort.join(",") ~ ">"' !! Empty);
    EVAL 'sub (' ~ signature-text(%s) ~ ') { (' ~ @parts.map({ "$_, " }).join ~ ').join(" ") }'
}
# The arguments of a call: positionals, some of them lists, and names.
sub a-call() { (((^rnd(7)).map({ rnd(5) ?? "v{rnd(9)}" !! (^rnd(3)).map({ "i{rnd(9)}" }).eager.List.item }).eager.List), <r d p x y>.grep({ rnd(3) == 0 }).eager.List) }
my @cases = @shapes.map(-> %s { (%s, compiled(%s), (((), <x y>), |(^12).map({ a-call() }).eager).List) }).eager.List;

# What the call gives, or Nil when the arguments do not fit.
sub model(%s, @pos, @names) {
    my @p = @pos;
    return Nil if @p < %s<req>;
    return Nil if @p > %s<req> + %s<opt> && !%s<slurpy>;
    return Nil if 'r' (elem) %s<named> && !('r' (elem) @names);
    my @extra = @names.grep({ !($_ (elem) %s<named>) });
    return Nil if @extra && !%s<rest>;
    my @out = (^%s<req>).map({ @p[$_] });
    @out.push(@p[$_ + %s<req>]:exists ?? @p[$_ + %s<req>] !! "def{$_ + 1}") for ^%s<opt>;
    if %s<slurpy> {
        my @rest = @p.skip(%s<req> + %s<opt>);
        my @s = %s<slurpy>.starts-with('**') ?? @rest.map(*.raku.subst(/^ '$'/, ''))
             !! %s<slurpy>.starts-with('*')  ?? @rest.map({ |$_.List }).map(*.raku)
             !! (@rest == 1 && @rest[0] ~~ List ?? @rest[0].map(*.raku) !! @rest.map(*.raku.subst(/^ '$'/, '')));
        @out.push('[' ~ @s.join('; ') ~ ']');
    }
    @out.push("$_=" ~ ($_ (elem) @names ?? "n$_" !! $_ eq 'd' ?? 'dd' !! 'undef')) for |%s<named>;
    @out.push('<' ~ @extra.sort.join(',') ~ '>') if %s<rest>;
    @out.join(' ')
}
# A list as an argument, not in a scalar container.
sub arguments(@pos, @names) { Capture.new(list => @pos.map(*<>).eager.List, hash => %( @names.map({ $_ => "n$_" }) )) }

law 'a capture made from a list that map gives holds its values', int-lists(:n(60)), -> @l { my $c = Capture.new(list => @l.map(* + 1).List); equal($c.elems, +@l) && alike($c.list, @l.map(* + 1).List) };

law 'a call binds as the model says, or does not bind at all', @cases, -> (%s, &f, @calls) {
    my $bad;
    for @calls -> (@pos, @names) {
        my $want = model(%s, @pos, @names);
        my $c = arguments(@pos, @names);
        my $got;
        my $e = exception-of({ $got = f(|$c) });
        next if $want.defined ?? (!$e.defined && $got.subst('$(', '(', :g) eq $want.subst('$(', '(', :g)) !! $e.defined;
        $bad = Mismatch.new(got => ($e.defined ?? $e.message.lines[0] !! $got), want => $want // 'no binding', how => signature-text(%s) ~ ' called with ' ~ $c.raku);
        last;
    }
    $bad // True };
# The first call for which the question &ask is not answered as the call itself does.
sub disagreement(%s, &f, @calls, &ask) {
    for @calls -> (@pos, @names) {
        my $c = arguments(@pos, @names);
        my $binds = !exception-of({ f(|$c) }).defined;
        return Mismatch.new(got => ask($c), want => $binds, how => signature-text(%s) ~ ' with ' ~ $c.raku) unless ask($c) === $binds;
    }
    True
}
law 'a capture matches a signature exactly when the call binds', @cases, -> (%s, &f, @calls) { disagreement(%s, &f, @calls, { ?($_ ~~ &f.signature) }) };
law 'cando finds the sub exactly when the call binds',           @cases, -> (%s, &f, @calls) { disagreement(%s, &f, @calls, { ?&f.cando($_) }) };
law 'arity is the number of required positionals, count that of all, a slurpy makes it Inf', @cases, -> (%s, &f, $) {
    ('arity' => equal(&f.arity, %s<req>), 'count' => (%s<slurpy> ?? &f.count == Inf !! equal(&f.count, %s<req> + %s<opt>)),
     'signature.arity' => equal(&f.signature.arity, &f.arity), 'signature.count' => &f.signature.count == &f.count) };
law 'a call with n positionals binds exactly for arity <= n <= count', @cases, -> (%s, &f, $) {
    my %need = 'r' (elem) %s<named> ?? { r => 1 } !! {};
    alike((0 .. 8).grep(-> $n { !exception-of({ f(|('a' xx $n), |%need) }).defined }).List, (0 .. 8).grep({ &f.arity <= $_ <= &f.count }).List) };
law 'the parameters of a signature are those written, in order', @cases, -> (%s, &f, $) {
    my @p = &f.signature.params;
    ('names' => same-str(@p.map(*.name).join(' '), (|(1 .. %s<req>).map({ "\$q$_" }), |(1 .. %s<opt>).map({ "\$o$_" }), |(%s<slurpy> ?? '@s' !! Empty), |%s<named>.map({ "\$$_" }), |(%s<rest> ?? '%h' !! Empty)).join(' ')),
     'optional' => equal(@p.grep(*.optional).elems, %s<opt> + %s<named>.grep(* ne 'r').elems),
     'named' => equal(@p.grep({ .named }).elems, %s<named>.elems + ?%s<rest>), 'slurpy' => equal(@p.grep(*.slurpy).elems, ?%s<slurpy> + ?%s<rest>)) };

# Order and errors.
my @bad-orders = '$a?, $b', '$a = 1, $b', '*@a, $b', '*@a, $b?', ':$a, $b', '*%a, $b', '$a?, *@b, $c';
law 'a required positional cannot follow an optional, a slurpy or a named one', @bad-orders, -> $s {
    throws-a({ EVAL "sub ($s) \{ \}" }, X::Parameter::WrongOrder) };
law 'two parameters of one name are an error', ('$a, $a', '@a, @a', '%a, %a', '&a, &a', '\a, \a', '::T, ::T', '$a, :$a'), -> $s {
    throws-a({ EVAL "sub ($s) \{ \}" }, X::Redeclaration) };
law 'a sub in which an invocant is declared is an error', ('$a:', '$a: $b'), -> $s {
    ('sub' => throws-a({ EVAL "sub f($s) \{ \}" }, X::Syntax::Signature::InvocantNotAllowed),
     'pointy' => throws-a({ EVAL "-> $s \{ \}" }, X::Syntax::Signature::InvocantNotAllowed)) };
law 'the message of a failed call names the sub, the types given and the signature', (1 .. 4).list, -> $n {
    my $e = exception-of({ EVAL 'sub wanted($a, @b) { }; my @args = 1 .. ' ~ ($n == 2 ?? 3 !! $n) ~ '; wanted(' ~ (1 .. ($n == 2 ?? 3 !! $n)).join(', ') ~ ')' });
    my $m = $e.defined ?? $e.message !! '';
    ('call' => $m.contains('wanted(' ~ ('Int' xx ($n == 2 ?? 3 !! $n)).join(', ') ~ ')'), 'signature' => $m.contains('($a, @b)')) };

done-laws;
