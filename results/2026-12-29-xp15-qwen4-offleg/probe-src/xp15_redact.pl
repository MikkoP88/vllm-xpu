#!/usr/bin/perl
# The XP-15 bank redaction pass (law 8, byte-exact perl -- MSYS sed
# injects CRLF): serve.log alone carries the address classes (the
# wholesale census over all 70 fetched files proved every other file
# clean). Pool form -> 10.100.8.<client>, bridge forms ->
# <bridge-addr>; the (?![0-9]) guard holds the quad boundary. Counts
# are measured by the s///g return, the byte delta derived from the
# measured counts -- never a hand count.
use strict;
use warnings;

my $f = $ARGV[0] or die "usage: xp15_redact.pl <file>\n";
open(my $in, "<", $f) or die "open $f: $!\n";
binmode($in);
local $/;
my $b = <$in>;
close($in);
my $len_in = length($b);

my $c_pool  = ($b =~ s/10\.100\.8\.6(?![0-9])/10.100.8.<client>/g);
my $c_br1   = ($b =~ s/172\.17\.0\.1(?![0-9])/<bridge-addr>/g);
my $c_br3   = ($b =~ s/172\.17\.0\.3(?![0-9])/<bridge-addr>/g);
my $delta = 7 * $c_pool + 3 * ($c_br1 + $c_br3);

open(my $out, ">", $f) or die "write $f: $!\n";
binmode($out);
print $out $b;
close($out);

printf("XP15_REDACT pool=%d bridge1=%d bridge3=%d len_in=%d len_out=%d delta=%d\n",
       $c_pool, $c_br1, $c_br3, $len_in, length($b), $delta);
die "delta mismatch\n" if $delta != length($b) - $len_in;
