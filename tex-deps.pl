#!/bin/env perl
# File: tex-deps.pl
#
# Extracts dependencies from LaTeX files compatible with make
#
# Copyright (C) 2020  Daniel Sonck <daniel@sonck.nl>
# 
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# 
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# 
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

use strict;

my $output = shift @ARGV;
my $depsTxt = "";

sub escape_space {
    $_ = shift;
    s/ /\\ /g;
    return $_;
}

while ( @ARGV > 0 ) {
    my $texfile = shift @ARGV;

    open my $FH, '<', $texfile;

    $depsTxt = $depsTxt.escape_space($texfile).".part: ".escape_space($texfile);

    my @exts = ("jpg", "jpeg","png");
    
    while (<$FH>) {
        if(/\input\{([^}]+)\}/) {
            my $inclusion = "${1}.part";
            $inclusion =~ s/ /\\ /g;
            $depsTxt = "$depsTxt $inclusion";
            
        }
        if(my @matches = m/\import\{([^}]+)\}\{([^}]+)\}/g) {
            while(@matches > 1) {
                my $dir = shift @matches;
                my $file = shift @matches;
                @matches = map { escape_space $_ } @matches;
                $depsTxt = $depsTxt." \"$dir$file\"";
            }
        }
        if(/\includegraphics\{([^}]+)\}/) {
            my $found = 0;
            foreach my $ext ( @exts ) {
                my $graphic = "images/$1.$ext";
                $graphic =~ s/ /\\ /g;
                if ( -e $graphic ) {
                    $depsTxt = "$depsTxt $graphic";
                    $found = 1;
                }
            }
            if(!$found) {
                $depsTxt = $depsTxt." \"images/${1}\""
            }
        }
    }
    
    close($FH);

#     print qq{\n\t\@echo "Analyzing \$(subst .part,,\$\@)"\t\@cat \$<\n\t\@echo \$^\n\t\@touch \$\@\n};
    $depsTxt = $depsTxt."\n";
}

if (! -e $output) {
    open my $depH, '>', $output;
    close $depH;
}

open my $depH, '<', $output;
read $depH, my $origTxt, -s $depH;
close $depH;

if ( $origTxt ne $depsTxt ) {
    print "Updating dependencies\n";
    open my $depH, '>', $output;
    print $depH $depsTxt;
    close $depH;
}
