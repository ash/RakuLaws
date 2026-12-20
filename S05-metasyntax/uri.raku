# Laws behind roast/S05-metasyntax/longest-alternative.t:166-416: a large grammar whose alternatives must be chosen well, and
# a token with more than a hundred alternatives. Both grammars are those of the Roast file.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

grammar IETF::RFC_Grammar::IPv6 {
    token IPv6address       {
                                                [ <.h16> ':' ] ** 6 <.ls32> |
                                           '::' [ <.h16> ':' ] ** 5 <.ls32> |
        [                        <.h16> ]? '::' [ <.h16> ':' ] ** 4 <.ls32> |
        [ [ <.sep_h16> ]?        <.h16> ]? '::' [ <.h16> ':' ] ** 3 <.ls32> |
        [ [ <.sep_h16> ] ** 0..2 <.h16> ]? '::' [ <.h16> ':' ] ** 2 <.ls32> |
        [ [ <.sep_h16> ] ** 0..3 <.h16> ]? '::' <.h16> ':'          <.ls32> |
        [ [ <.sep_h16> ] ** 0..4 <.h16> ]? '::'                     <.ls32> |
        [ [ <.sep_h16> ] ** 0..5 <.h16> ]? '::'                     <.h16>  |
        [ [ <.sep_h16> ] ** 0..6 <.h16> ]? '::'
    };

    # token avoiding backtracking happiness
    token sep_h16           { [ <.h16> ':' <!before ':'>] }

    token ls32              { [<.h16> ':' <.h16>] | <.IPv4address> };
    token h16               { <.xdigit> ** 1..4 };

    token IPv4address       {
        <.dec_octet> '.' <.dec_octet> '.' <.dec_octet> '.' <.dec_octet>
    };

    token dec_octet         {
        '25' <[0..5]>           |   # 250 - 255
        '2' <[0..4]> <.digit>   |   # 200 - 249
        '1' <.digit> ** 2       |   # 100 - 199
        <[1..9]> <.digit>       |   # 10 - 99
        <.digit>                    # 0 - 9
    }
}

grammar IETF::RFC_Grammar::URI is IETF::RFC_Grammar::IPv6 {
    token TOP               { <URI_reference> };
    token TOP_non_empty     { <URI> | <relative_ref_non_empty> };
    token TOP_validating    { ^ <URI_reference> $ };
    token URI_reference     { <URI> | <relative_ref> };

    token absolute_URI      { <scheme> ':' <.hier_part> [ '?' query ]? };

    token relative_ref      {
        <relative_part> [ '?' <query> ]? [ '#' <fragment> ]?
    };
    token relative_part     {
        '//' <authority> <path_abempty>     |
        <path_absolute>                     |
        <path_noscheme>                     |
        <path_empty>
    };

    token relative_ref_non_empty      {
        <relative_part_non_empty> [ '?' <query> ]? [ '#' <fragment> ]?
    };
    token relative_part_non_empty     {
        '//' <authority> <path_abempty>     |
        <path_absolute>                     |
        <path_noscheme>
    };

    token URI               {
        <scheme> ':' <hier_part> ['?' <query> ]?  [ '#' <fragment> ]?
    };

    token hier_part     {
        '//' <authority> <path_abempty>     |
        <path_absolute>                     |
        <path_rootless>                     |
        <path_empty>
    };

    token scheme            { <.uri_alpha> <[\-+.] +uri_alpha +digit>* };

    token authority         { [ <userinfo> '@' ]? <host> [ ':' <port> ]? };
    token userinfo          {
        [ ':' | <likely_userinfo_component> ]*
    };
    # the rfc refers to username:password as deprecated
    token likely_userinfo_component {
        <+unreserved +sub_delims>+ | <.pct_encoded>+
    };
    token host              { <IPv4address> | <IP_literal> | <reg_name> };
    token port              { <.digit>* };

    token IP_literal        { '[' [ <IPv6address> | <IPvFuture> ] ']' };
    token IPvFuture         {
        'v' <.xdigit>+ '.' <[:] +unreserved +sub_delims>+
    };
    token reg_name          { [ <+unreserved +sub_delims> | <.pct_encoded> ]* };

    token path_abempty      { [ '/' <segment> ]* };
    token path_absolute     { '/' [ <segment_nz> [ '/' <segment> ]* ]? };
    token path_noscheme     { <segment_nz_nc> [ '/' <segment> ]* };
    token path_rootless     { <segment_nz> [ '/' <segment> ]* };
    token path_empty        { <.pchar> ** 0 }; # yes - zero characters

    token   segment         { <.pchar>* };
    token   segment_nz      { <.pchar>+ };
    token   segment_nz_nc   { [ <+unenc_pchar - [:]> | <.pct_encoded> ] + };

    token query             { <.fragment> };
    token fragment          { [ <[/?] +unenc_pchar> | <.pct_encoded> ]* };

    token pchar             { <.unenc_pchar> | <.pct_encoded> };
    token unenc_pchar       { <[:@] +unreserved +sub_delims> };

    token pct_encoded       { '%' <.xdigit> <.xdigit> };

    token unreserved        { <[\-._~] +uri_alphanum> };

    token reserved          { <+gen_delims +sub_delims> };

    token gen_delims        { <[:/?\#\[\]@]> };
    token sub_delims        { <[;!$&'()*+,=]> };

    token uri_alphanum      { <+uri_alpha +digit> };
    token uri_alpha         { <[A..Za..z]> };
}

# A URI put together from its parts, and the parts read back.
my @schemes = <http ftp urn x-1 h2+tls>; my @hosts = 'example.com', 'a.b-c.d', 'localhost', '', '10.0.0.255', '[::1]', '[2001:db8::7]', 'x%20y';
my @uris = (|(('http', 'example.com', '80', ('about', 'us'), 'foo', 'bar'),), |(^60).map({ (@schemes[rnd(5)], @hosts[rnd(8)], (Any, '80', '')[rnd(3)], (^rnd(4)).map({ <about us a%41 ~x:y ; @>[rnd(6)] }).eager.List, (Any, 'foo', 'a=b&c=/?', '')[rnd(4)], (Any, 'bar', 'x?y')[rnd(3)]) })).eager;
law 'a URI is taken apart into what it was made of', @uris, -> $scheme, $host, $port, @path, $query, $fragment {
    my $authority = $host ~ ($port.defined ?? ":$port" !! ''); my $path = @path.map({ "/$_" }).join; my $s = "$scheme://$authority$path" ~ ($query.defined ?? "?$query" !! '') ~ ($fragment.defined ?? "#$fragment" !! '');
    my $m = IETF::RFC_Grammar::URI.subparse($s); my $u = $m<URI_reference><URI>; my $part = $u<hier_part>; my sub is($got, $want) { $want.defined ?? $got.defined && same-str(~$got, $want) !! !$got.defined }
    ('all of it' => same-str(~$m, $s), 'scheme' => is($u<scheme>, $scheme), 'host' => is($part<authority><host>, $host), 'port' => is($part<authority><port>, $port), 'path' => is($part<path_abempty>, $path) && alike(($part<path_abempty><segment> // ()).map(~*).List, @path.List), 'query' => is($u<query>, $query), 'fragment' => is($u<fragment>, $fragment)) };
law 'the kind of host is the longest that fits', (('example.com', 'reg_name'), ('10.0.0.255', 'IPv4address'), ('10.0.0.255x', 'reg_name'), ('10.0.0.2555', 'reg_name'), ('[::1]', 'IP_literal'), ('[2001:db8::7]', 'IP_literal'), ('[1:2:3:4:5:6:7:8]', 'IP_literal'), ('', 'reg_name')), -> $host, $kind { my $m = IETF::RFC_Grammar::URI.parse($host, :rule<host>); ('all of it' => same-str(~$m, $host), 'kind' => alike($m.hash.keys.List, ($kind,))) };
law 'the tree of a URI as .gist writes it', [1], -> $ { same-str(IETF::RFC_Grammar::URI.subparse('http://example.com:80/about/us?foo#bar').gist, q:to/END/.subst("\r\n", "\n", :g).chop) };
    ｢http://example.com:80/about/us?foo#bar｣
     URI_reference => ｢http://example.com:80/about/us?foo#bar｣
      URI => ｢http://example.com:80/about/us?foo#bar｣
       scheme => ｢http｣
       hier_part => ｢//example.com:80/about/us｣
        authority => ｢example.com:80｣
         host => ｢example.com｣
          reg_name => ｢example.com｣
         port => ｢80｣
        path_abempty => ｢/about/us｣
         segment => ｢about｣
         segment => ｢us｣
       query => ｢foo｣
       fragment => ｢bar｣
    END

my grammar WithHugeToken {
    token TOP {
        <huge>+
    }
    token huge {
          <[\x[0041]..\x[005A]]>
        | <[\x[0061]..\x[007A]]>
        | <[\x[0388]..\x[038A]]>
        | <[\x[038E]..\x[03A1]]>
        | <[\x[03A3]..\x[03CE]]>
        | <[\x[03D0]..\x[03D7]]>
        | <[\x[03DA]..\x[03F3]]>
        | <[\x[0400]..\x[0481]]>
        | <[\x[048C]..\x[04C4]]>
        | <[\x[04C7]..\x[04C8]]>
        | <[\x[04CB]..\x[04CC]]>
        | <[\x[04D0]..\x[04F5]]>
        | <[\x[04F8]..\x[04F9]]>
        | <[\x[0531]..\x[0556]]>
        | <[\x[06E5]..\x[06E6]]>
        | <[\x[06FA]..\x[06FC]]>
        | <[\x[1312]..\x[1315]]>
        | <[\x[1318]..\x[131E]]>
        | <[\x[1320]..\x[1346]]>
        | <[\x[1348]..\x[135A]]>
        | <[\x[13A0]..\x[13B0]]>
        | <[\x[13B1]..\x[13F4]]>
        | <[\x[1401]..\x[1676]]>
        | <[\x[1681]..\x[169A]]>
        | <[\x[16A0]..\x[16EA]]>
        | <[\x[1780]..\x[17B3]]>
        | <[\x[1820]..\x[1877]]>
        | <[\x[1880]..\x[18A8]]>
        | <[\x[1E00]..\x[1E9B]]>
        | <[\x[1EA0]..\x[1EE0]]>
        | <[\x[1EE1]..\x[1EF9]]>
        | <[\x[1F00]..\x[1F15]]>
        | <[\x[1F18]..\x[1F1D]]>
        | <[\x[1F20]..\x[1F39]]>
        | <[\x[1F3A]..\x[1F45]]>
        | <[\x[1F48]..\x[1F4D]]>
        | <[\x[1F50]..\x[1F57]]>
        | <[\x[210A]..\x[2113]]>
        | <[\x[2119]..\x[211D]]>
        | <[\x[212A]..\x[212D]]>
        | <[\x[212F]..\x[2131]]>
        | <[\x[2133]..\x[2139]]>
        | <[\x[2160]..\x[2183]]>
        | <[\x[3005]..\x[3007]]>
        | <[\x[3021]..\x[3029]]>
        | <[\x[3031]..\x[3035]]>
        | <[\x[3038]..\x[303A]]>
        | <[\x[3041]..\x[3094]]>
        | <[\x[309D]..\x[309E]]>
        | <[\x[30A1]..\x[30FA]]>
        | <[\x[30FC]..\x[30FE]]>
        | <[\x[3105]..\x[312C]]>
        | <[\x[3131]..\x[318E]]>
        | <[\x[31A0]..\x[31B7]]>
        | <[\x[A000]..\x[A48C]]>
        | <[\x[F900]..\x[FA2D]]>
        | <[\x[FB00]..\x[FB06]]>
        | <[\x[FB13]..\x[FB17]]>
        | <[\x[FB1F]..\x[FB28]]>
        | <[\x[FB2A]..\x[FB36]]>
        | <[\x[FB38]..\x[FB3C]]>
        | <[\x[FB40]..\x[FB41]]>
        | <[\x[FB43]..\x[FB44]]>
        | <[\x[FB46]..\x[FBB1]]>
        | <[\x[FBD3]..\x[FD3D]]>
        | <[\x[FD50]..\x[FD8F]]>
        | <[\x[FD92]..\x[FDC7]]>
        | <[\x[FDF0]..\x[FDFB]]>
        | <[\x[FE70]..\x[FE72]]>
        | <[\x[FE76]..\x[FEFC]]>
        | <[\x[FF21]..\x[FF3A]]>
        | <[\x[FF41]..\x[FF5A]]>
        | <[\x[FF66]..\x[FFBE]]>
        | <[\x[FFC2]..\x[FFC7]]>
        | <[\x[FFCA]..\x[FFCF]]>
        | <[\x[FFD2]..\x[FFD7]]>
        | <[\x[FFDA]..\x[FFDC]]>
        | \x[038C]
        | \x[0559]
        | \x[06D5]
        | \x[0710]
        | \x[1310]
        | \x[2115]
        | \x[2124]
        | \x[2126]
        | \x[2128]
        | \x[3400]
        | \x[4DB5]
        | \x[4E00]
        | \x[9FA5]
        | \x[AC00]
        | \x[D7A3]
        | \x[FB1D]
        | \x[FB3E]
        | \x[FE74]
    }
}

law 'a token of many alternatives, used many times', (1, 100, 10000), -> $n { my $m = WithHugeToken.parse('a' x $n); $m && equal($m.chars, $n) && equal($m<huge>.elems, $n) };
law 'and each of its ranges and single characters is found', ("\x[41]", "z", "\x[038C]", "\x[0388]", "\x[0481]", "\x[0482]", "\x[FE74]", "\x[FFDC]", "\x[FFDD]", "\x[1346]", "\x[4E00]", "\x[4E01]", '1', ' '), -> $c { alike(so(WithHugeToken.parse($c)), so $c eq none("\x[0482]", "\x[FFDD]", "\x[4E01]", '1', ' ')) };

done-laws;
