#!/usr/bin/perl

require IO::Socket;require Term::Screen;

my $sock = new IO::Socket::INET (
	PeerAddr => '192.168.1.248',
	PeerPort => '4242',
	Proto => 'tcp',
);

die "Could not connect: $!\n" unless $sock;

$scr = new Term::Screen;
$scr->clrscr;

$clientnumber = $ARGV[0];       # place of monitor 
$dlength = 4;			# width of screen (displaychars)

require "ascii.dat";		# load ascii-chars
$cwidth = 8;			# width of chars
#$pos_x = 5;
#$pos_y = 20;
$screenwidth=80;		# width of screen (chars)
#$printchar='#';			# print with this char

$_CHARWIDTH=8;$_CHARHEIGHT=8;   # width of printeble char
$_SCREENWIDTH=@ENV{'COLUMNS'};	# screen width (chars)
if ($_SCREENWIDTH=="") { $_SCREENWIDTH=80; }

$_PRINTCHAR="\333";		# build chars w/ this chars

##
## HANDSHAKE + clientnumber 
##
## AC<nnn> 
##
#################################

print $sock "AC".$clientnumber;  


##
## WAIT FOR INPUT
##
#################################

while (<$sock>) {
  $rpl=$_;
 
  ##
  ## PULSE + sequence number
  ##
  ## P<nnn> 
  ##
  ###########################

  if (substr($rpl,0,1) eq 'P') {   
    $pos=substr($rpl,1,3);
    PUTSTRING(substr($message,(($clientnumber*4)+$pos)%$txtlen,$dlength),1,1);
  }

  ##
  ## TEXT + length + text
  ##
  ## T<nnn><sss...s> 
  ##
  ##############################

  if (substr($rpl,0,1) eq 'T') { 
    $txtlen=substr($rpl,1,3);
    $message=substr($rpl,4,$txtlen);
  }

  ##
  ## RESET
  ##
  ## R
  ##
  ###############################

  if (substr($rpl,0,1) eq 'R') { 
    $scr->clrscr;
  }

  ##
  ## MODE + modenumber
  ##
  ## M<nnn>
  ##
  ################################

  if (substr($rpl,0,1) eq 'M') { 
    $mode=substr($rpl,1,3);
  }

  ##
  ## QUIT
  ##
  #################################

  if ($scr->key_pressed()) { close $sock;$scr->at(10,0);die("Don't touch me!\n"); }
}


sub PUTSTRING {
 $DISPLAYSTRING=@_[0];$POS_X=@_[1];$POS_Y=@_[2];
 for ($OFFSET=0;$OFFSET<length($DISPLAYSTRING);$OFFSET++) {
   $INCHAR=ord(substr($DISPLAYSTRING,$OFFSET,1))-1;
   $CPOS_X=$POS_X+($OFFSET*($_CHARWIDTH+1));
   $CPOS_Y=$POS_Y;
   if ($CPOS_X+$_CHARWIDTH<$_SCREENWIDTH) { 
     foreach $LINE (@{$_ASCIITAB[$INCHAR]}) { 
       $LINE=~s/1/$_PRINTCHAR$_PRINTCHAR/g;$scr->at($CPOS_Y*2,$CPOS_X*2)->puts($LINE."    ")->at($CPOS_Y*2+1,$CPOS_X*2)->puts($LINE."    "); 
       $CPOS_Y++;
     } 
   }
 }
}



close $sock;
